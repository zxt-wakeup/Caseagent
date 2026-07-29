--@exclude_output=argo_2.dwd_forecast_dish_sale_data_df
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di

--odps sql 
--********************************************************************--
--create time:2025-10-28 19:00:57
--********************************************************************--
--预测菜品转物料
--锅底口味物料转换


WITH 
------门店区域BOM
md AS (
    SELECT store_code,store_old_code,pos_store_id,store_name,store_old_name,NVL(city_code,1) AS city_id,1 AS cou
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        and nation_code = 'CHN'
),
st AS (
    SELECT --门店
        md.pos_store_id,md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM (
        select *
        from udi.src_aidish_pro_bom_area_df
        WHERE ds = '${bizdate}' 
            AND area_type = 3 --在BOM区域表中查找出门店级别
            AND change_status = "1" 
            AND channel_code IN ('SFWM','POS','315')
            AND dr ='N'
    ) AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
),
ct AS (
    SELECT --城市
        md.pos_store_id,md.store_code,bom_relate_id,dish_code
        ,2 AS rn --将城市级别设置为2
    FROM (
        select *
        from udi.src_aidish_pro_bom_area_df
        WHERE ds = '${bizdate}' 
            AND area_type = 2 --在BOM区域表中查找出城市级别
            AND change_status = "1" 
            AND channel_code IN ('SFWM','POS','315')
            AND dr ='N'
    ) AS a --bom区域
    JOIN md
    ON a.area_code = md.city_id
),
cou AS (
    SELECT --全国
        md.pos_store_id,md.store_code,bom_relate_id,dish_code
        ,1 AS rn --将全国级别设置为1
    FROM (
        select *
        from udi.src_aidish_pro_bom_area_df
        WHERE ds = '${bizdate}' 
            AND area_type = 1 --在BOM区域表中查找出全国级别
            AND change_status = "1" 
            AND channel_code IN ('SFWM','POS','315')
            AND dr ='N'
    ) AS a --bom区域
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
),
d_bom AS ( --将城市和全国的区分出来，合并在一起
    SELECT pos_store_id,store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT pos_store_id,store_code,bom_relate_id,dish_code,rn FROM ct --城市
    UNION ALL
    SELECT pos_store_id,store_code,bom_relate_id,dish_code,rn FROM cou --全国
),
------损耗率
loss AS (
    SELECT dish_code,material_code,MAX(loss_rate)
        ,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate --获取出来物料的损耗率
    FROM udi.ods_chain_pro_dish_loss_record_df  --菜品损耗率维护表
    WHERE ds = '${bizdate}'
        AND loss_rate > 0 --将损耗率大于0的筛选出来
        AND dr = 'N'
    GROUP BY dish_code,material_code
),
----锅底类
----口味
tb AS ( --主要作用，取出 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id)
    SELECT pos_store_id,store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,
        material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit --物料单位
        ,dish_unicode,standard_relate_id,deduct_id
    FROM (
        SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
            ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
            ,b.materia_relate_id,b.material_code,b.material_name,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
            --根据库存单位用量取出口味相关信息
            ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code,materia_relate_id,taste_relate_id ORDER BY CAST (b.stock_usage AS double) DESC) rn1 
        FROM(
            SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
                ,taste_relate_id --关联口味id
                ,bom_material_type,deduct_id,relate_id
            FROM (
                select pos_store_id,store_code,bom_relate_id,dish_code
                from (
                    SELECT 
                        pos_store_id,store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,dish_code ORDER BY rn DESC) rn --根据区域取数据，先取地区再取全国
                    FROM d_bom --将全国、区域的菜和bom关系列出来
                )
                WHERE rn = 1 
            ) a --取出店、菜品、bom关系
            JOIN (
                SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
                FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                WHERE dr = 'N'
                AND ds = '${bizdate}'
                AND bom_material_type = '2' --只看有口味BOM的
            ) wl 
            ON a.bom_relate_id = wl.bom_relate_id           
        ) AS a
        INNER JOIN (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df --库存消耗表
            WHERE ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        ) b
        ON  a.relate_id = b.materia_relate_id
    )
    WHERE rn1 = 1
),
priority AS (
    SELECT pos_store_id,store_code,material_code,dish_unicode,materia_relate_id 
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
        AND rn = 1
),

kw_zb_forecast_qty as (
    SELECT a.pos_store_id
        ,a.store_code
        ,a.dish_unicode
        ,a.dish_code
        ,a.adb_time
        ,a.forecast_qty*gd.dl_ro AS forecast_qty --将锅底的销量 * 单独口味的比例
        ,gd.id --口味关联id
        ,a.version
        ,a.ds        
    FROM (
        SELECT COALESCE(md1.store_code,md2.store_code) as store_code            --门店编码
            ,COALESCE(md1.pos_store_id,md2.pos_store_id) as pos_store_id
            ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
            ,a.adb_time
            ,SUM(a.forecast_qty) AS forecast_qty --菜品预测销量
            ,a.dish_code
            ,a.version
            ,a.ds
        FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a --取出销量预测表
        left join md md1
        on a.store_code = md1.store_code
        left join md md2
        on a.store_code = md2.store_old_code
        WHERE a.ds > '${bizdate}'
            AND a.ds <= '${bizdate_8}'
            AND a.model = 'final'
            AND (a.dish_type_children_code = '19999' --限制锅底类
                OR
                replace(dish_unicode,'pg_','') in (
                    select dish_unicode 
                    from alg_prd.ads_forecast_dish_sale_evaluation_di 
                    WHERE ds > '${bizdate}'
                        AND ds <= '${bizdate_8}'
                        AND model = 'final'
                        AND dish_type_children_code = '19999'
                    GROUP BY dish_unicode
                )
                OR replace(dish_unicode,'pg_','') = '1002416' --临时策略 添加虎皮凤爪口味BOM                     
            )
        GROUP BY COALESCE(md1.store_code,md2.store_code),
            COALESCE(md1.pos_store_id,md2.pos_store_id),
            REPLACE(a.dish_unicode,'pg_',''),a.dish_code,a.adb_time,a.version,a.ds
    ) AS a   
    LEFT JOIN (
        select *
        from argo_2.dwd_pot_dish_month_ratio_df
        where ds = MAX_PT('argo_2.dwd_pot_dish_month_ratio_df')
            AND practice_all <> '00' --口味锅底 只把有口味配置的取出
    ) AS gd --锅底口味销量表
    ON a.pos_store_id = gd.pos_store_id
        AND a.dish_unicode = gd.dish_unicode
                
),
gd_kw AS (
    SELECT pos_store_id     --pos门店id
        ,store_code         --门店编码
        ,material_code     --物料编码
        ,max(material_name) as material_name    --物料名称
        ,material_base_unit_code        --库存名称
        ,adb_time AS biz_date        --销售日
        ,CAST (SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator)) AS FLOAT) AS forecast_qty --预测量
        ,version AS forecast_version --版本
        ,'final'  AS source           --来源
        ,ds      AS calc_date        --计算日
        ,GETDATE() AS etl_time         --数据时间
    FROM (
        SELECT --主要作用是 取出 店 物料 预测日期 预测销量
            a.store_code,a.pos_store_id,tb.material_code,tb.material_name,c.material_base_unit_code,a.adb_time
            ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty --加上损耗率之后的销量
            ,tb.stock_usage --库存单位用量
            ,c.unit_denominator --基本单位分母
            ,c.unit_molecule    --分子
            ,a.version
            ,j.ds
        FROM kw_zb_forecast_qty AS a --主要作用是 取出口味预测销量 和 口味关联id
        LEFT JOIN tb --拿到之前的 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id) 关联信息
        ON a.dish_unicode = tb.dish_unicode
            AND a.id = tb.taste_relate_id
            AND a.pos_store_id = tb.pos_store_id
        LEFT JOIN loss --拿到损耗率
        ON loss.dish_code = a.dish_code
            AND loss.material_code = tb.material_code
        JOIN (
            SELECT forecast_date,ds
            FROM (
                SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                FROM alg_prd.dws_forecast_dish_sale_result_di
                WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                    AND forecast_date > '${bizdate}'
                    AND forecast_date <= '${bizdate_8}'
                group by forecast_date,ds
            )
            WHERE rn1 = 1
        ) AS j --主要为取出最新版的预测数据 没有其他功能
        ON j.forecast_date = a.ds
        JOIN (
            select *
            from argo_2.dwd_jxc_scm_material_unit_base_df
            where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) AS c --基本单位 功能为用于基本单位转换
        ON tb.material_code = c.material_code
            AND tb.stock_unit_code = c.material_unit_code --物料单位code关联
            AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb.stock_usage,0) AS FLOAT) >= 0
        JOIN priority e --优先级表
        ON  tb.material_code = e.material_code AND a.pos_store_id = e.pos_store_id
            AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb.materia_relate_id = e.materia_relate_id
    )
    GROUP BY pos_store_id,store_code,material_code,material_base_unit_code,adb_time,version,ds
)

insert overwrite table argo_2_dev.dwd_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}',type = 'pot_taste')
SELECT 
    pos_store_id
    ,store_code         
    ,material_code
    ,material_name     
    ,material_base_unit_code        
    ,biz_date            
    ,CAST(CASE 
        WHEN material_code = '4040006' THEN NVL(forecast_qty*0.9,0)
        ELSE NVL(forecast_qty,0) END
        AS FLOAT)  AS forecast_qty
    ,forecast_version 
    ,source           
    ,calc_date
    ,GETDATE() AS etl_time
    ,1 AS flag       
FROM gd_kw --锅底 口味
;

SELECT a.*
FROM argo_2_dev.dwd_forecast_dish_sale_data_df AS a
LEFT JOIN argo_2.dwd_forecast_dish_sale_data_df AS b
   ON a.pos_store_id = b.pos_store_id
   AND a.material_code = b.material_code
   AND b.type = 'pot_taste'
   AND b.ds = 2026040910
WHERE a.ds = 20260409
  AND a.type = 'pot_taste'
  AND b.material_code is null
  AND a.biz_date = '20260410'
  ;