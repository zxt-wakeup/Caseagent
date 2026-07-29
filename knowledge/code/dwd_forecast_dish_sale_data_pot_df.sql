--@exclude_output=argo_2.dwd_forecast_dish_sale_data_df
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--create time:2025-10-28 16:28:49
--********************************************************************--
--预测菜品转物料
--锅底物料转换_非口味

WITH 
------门店区域BOM
md AS (
    SELECT store_code,store_old_code,pos_store_id,store_name,store_old_name,NVL(city_code,1) AS city_id,1 AS cou
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        and nation_code = 'CHN'
),
------损耗率
loss AS (
    SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = '${bizdate}'
        AND loss_rate > 0
        AND dr = 'N'
    GROUP BY dish_code,material_code
),
----锅底类
----非口味
tb2 AS (
    SELECT pos_store_id,store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit --物料单位
        ,dish_unicode,standard_relate_id,deduct_id
    FROM (
        SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
           ,b.materia_relate_id,b.material_code,b.material_name,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code,b.materia_relate_id ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        FROM(
            SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,relate_id
            FROM(
                SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
            ) a 
            JOIN (
                SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
                FROM udi.src_ipms_pro_bom_material_df 
                WHERE dr = 'N'
                    AND ds = '${bizdate}'
                    AND bom_material_type = '1' --只看无口味BOM的
            ) wl 
            ON a.bom_relate_id = wl.bom_relate_id    
        ) AS a
        INNER JOIN (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        ) b
        ON a.relate_id = b.materia_relate_id
    )
    WHERE rn1 = 1
),
priority AS (
    SELECT pos_store_id,store_code,material_code,dish_unicode,materia_relate_id 
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
        AND rn = 1
),

wkw_zb_forecast_qty as (
    SELECT a.store_code
        ,a.pos_store_id
        ,a.dish_unicode
        ,a.dish_code
        ,a.adb_time
        ,a.forecast_qty * NVL(gd.dl_ro,1) AS forecast_qty
        ,a.version
        ,a.ds        
    FROM (
        SELECT COALESCE(md1.store_code,md2.store_code) as store_code            --门店编码
            ,COALESCE(md1.pos_store_id,md2.pos_store_id) as pos_store_id
            ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
            ,a.dish_code
            ,a.adb_time
            ,SUM(IF(REPLACE(dish_unicode,'pg_','') = '86562',a.forecast_qty*1.2,a.forecast_qty)) AS forecast_qty
            ,MAX(a.version) AS version
            ,a.ds
        FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
        left join md md1
        on a.store_code = md1.store_code
        left join md md2
        on a.store_code = md2.store_old_code
        WHERE a.ds > '${bizdate}'
            AND a.ds <= '${bizdate_8}'
            AND a.model = 'final'
            AND (a.dish_type_children_code = '19999' --限制锅底类
                    OR replace(dish_unicode,'pg_','') in (
                        select dish_unicode 
                        from alg_prd.ads_forecast_dish_sale_evaluation_di 
                        WHERE ds > '${bizdate}'
                            AND ds <= '${bizdate_8}'
                            AND model = 'final'
                            AND dish_type_children_code = '19999'
                        GROUP BY 
                        dish_unicode
                    )
                )
        GROUP BY COALESCE(md1.store_code,md2.store_code),
            COALESCE(md1.pos_store_id,md2.pos_store_id),
            REPLACE(a.dish_unicode,'pg_',''),a.dish_code,a.adb_time,a.ds
    ) AS a   
    LEFT JOIN (
        SELECT pos_store_id
            ,dish_unicode
            ,IF(SUM(dl_ro)>=1,1,SUM(dl_ro))*0.9 AS dl_ro
        FROM argo_2.dwd_pot_dish_month_ratio_df AS gd --锅底口味销量表
        WHERE gd.ds = MAX_PT('argo_2.dwd_pot_dish_month_ratio_df')
            AND (gd.practice_all = '00' --无口味锅底
                    OR (id IN (
                            SELECT taste_relate_id -- +有口味但使用原有物料
                            FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                            WHERE ds = '${bizdate}'
                                AND dr = 'N'
                                AND bom_material_type = '2' --只看有口味BOM的
                                AND deduct_id IN ('2')
                        )
                        AND id NOT IN (
                            SELECT taste_relate_id -- +有口味但使用原有物料
                            FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                            WHERE ds = '${bizdate}'
                                AND dr = 'N'
                                AND bom_material_type = '2' --只看有口味BOM的
                                AND deduct_id IN ('1') --剔除掉更换物料的口味集
                            )
                    )
            )
        GROUP BY pos_store_id,dish_unicode
    ) AS gd
    ON a.pos_store_id = gd.pos_store_id
        AND a.dish_unicode = gd.dish_unicode
),
gd_wkw AS (
    SELECT 
        pos_store_id
        ,store_code         --门店编码
        ,material_code     --物料编码
        ,max(material_name) as material_name      --物料名称
        ,material_base_unit_code        --库存名称
        ,adb_time AS biz_date        --销售日
        ,CAST (SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator)) AS FLOAT) AS forecast_qty --预测量
        ,version AS forecast_version --版本
        ,'final'  AS source           --来源
        ,ds      AS calc_date        --计算日
        ,GETDATE() AS etl_time         --数据时间
    FROM (
        SELECT 
            a.store_code,a.pos_store_id,tb2.material_code,tb2.material_name,c.material_base_unit_code,a.adb_time
            ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
            ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
        FROM wkw_zb_forecast_qty AS a
        LEFT JOIN tb2 
        ON a.dish_unicode = tb2.dish_unicode
            AND a.pos_store_id = tb2.pos_store_id
        LEFT JOIN loss
        ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
        JOIN (
            SELECT forecast_date,ds
            FROM (
                SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                FROM alg_prd.dws_forecast_dish_sale_result_di
                WHERE ds = MAX_PT ('alg_prd.dws_forecast_dish_sale_result_di')
                    AND forecast_date > '${bizdate}'
                    AND forecast_date <= '${bizdate_8}'
                group by forecast_date,ds
            )
            WHERE rn1 = 1
        ) AS j
        ON j.forecast_date = a.ds
        JOIN (
            select *
            from argo_2.dwd_jxc_scm_material_unit_base_df
            where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df') 
        ) AS c --基本单位
        ON tb2.material_code = c.material_code
            AND tb2.stock_unit_code = c.material_unit_code
            AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
        JOIN priority e 
        ON tb2.material_code = e.material_code AND a.pos_store_id = e.pos_store_id
            AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
    )
    GROUP BY pos_store_id,store_code,material_code,material_base_unit_code,adb_time,version,ds
)

insert overwrite table argo_2.dwd_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}',type = 'pot')
SELECT 
    pos_store_id,
    store_code          
    ,material_code     
    ,material_name     
    ,material_base_unit_code        
    ,biz_date        
    ,CAST(CASE WHEN biz_date = '20240308' THEN NVL(forecast_qty*1.1,0)
            ELSE NVL(forecast_qty,0) END
        AS FLOAT)  AS forecast_qty
    ,forecast_version 
    ,source           
    ,calc_date   
    ,GETDATE() AS etl_time
    ,10 AS flag     
FROM gd_wkw --锅底 非口味
;
