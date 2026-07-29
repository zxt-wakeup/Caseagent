--@exclude_input=alg_prd.dwd_takeaway_forecast_model_di
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_output=argo_2.dwd_forecast_dish_sale_data_df
--@exclude_input=alg_prd.ods_takeaway_forecast_dish_di
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--odps sql 
--********************************************************************--
--create time:2025-10-28 19:59:41
--********************************************************************--
--预测菜品转物料
--菜品_非锅底(外卖)

WITH 
md AS (
    SELECT store_code,store_old_code,pos_store_id,store_name,store_old_name,customer_code as code,NVL(city_code,1) AS city_id,1 AS cou
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        and nation_code = 'CHN'
),
customer_product AS (
    SELECT 
        customer_code,sap_code 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY customer_code,sap_code
),
------损耗率
loss AS (
    SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = '${bizdate}'
        AND loss_rate > 0
    GROUP BY dish_code,material_code
),
------优先级
priority AS (
    SELECT pos_store_id,store_code,material_code,dish_unicode,materia_relate_id 
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
        AND rn = 1
),
------非锅底类菜品
tb_fgd AS ( 
    SELECT pos_store_id,store_code,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit --物料单位
        ,dish_unicode,standard_relate_id,materia_relate_id,priority
    FROM (
        SELECT a.pos_store_id,a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
            ,b.stock_unit_code,b.stock_unit --物料单位
            ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
            ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT pos_store_id,store_code,dish_code,bom_relate_id
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        ) b
        ON  a.bom_relate_id = b.bom_relate_id    
    )
    WHERE rn1 = 1
),
fgd AS (
    SELECT  pos_store_id        --pos门店id
        ,store_code                --门店编码
        ,material_code       --物料编码
        ,MAX(material_name) AS material_name     --物料名称
        ,material_base_unit_code               --库存名称
        ,adb_time AS biz_date                  --销售日
        ,CAST (SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_qty --预测量
        ,version AS forecast_version --版本
        ,'final'  AS source            --来源
        ,ds      AS calc_date        --计算日
        ,GETDATE() AS etl_time         --数据时间
    FROM (
        SELECT 
            a.store_code,a.pos_store_id,tb2.material_code,tb2.material_name,c.material_base_unit_code,a.adb_time
            ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
            ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,a.ds
        FROM (
            SELECT COALESCE(md1.store_code,md2.store_code) as store_code            --门店编码
                ,COALESCE(md1.pos_store_id,md2.pos_store_id) as pos_store_id
                ,dish_unicode
                ,adb_time
                ,dish_code
                ,SUM(qty) AS forecast_qty
                ,version
                ,ds
            FROM alg_prd.dwd_takeaway_forecast_model_di AS a  ---外卖预测量
            left join md md1
            on a.store_code = md1.store_code
            left join md md2
            on a.store_code = md2.store_old_code
            WHERE ds = '${bizdate}'
                AND adb_time > '${bizdate}'
                AND adb_time <= '${bizdate_8}'
                AND EXISTS(
                    SELECT 1 
                    FROM alg_prd.ods_takeaway_forecast_dish_di AS b
                    WHERE b.ds > '${bizdate_7}'
                        AND a.store_code = b.store_code 
                        AND a.dish_unicode = b.dish_unicode
                )
            GROUP BY COALESCE(md1.store_code,md2.store_code)
                ,COALESCE(md1.pos_store_id,md2.pos_store_id)
                ,dish_unicode
                ,adb_time
                ,dish_code
                ,version
                ,ds
        ) AS a
        LEFT JOIN tb_fgd AS tb2 
        ON a.dish_unicode = tb2.dish_unicode
            AND a.pos_store_id = tb2.pos_store_id
        LEFT JOIN loss
        ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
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


insert overwrite table argo_2.dwd_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}',type = 'tak')
SELECT fgd.pos_store_id     --pos门店id
    ,fgd.store_code         --门店编码
    ,fgd.material_code     --物料编码
    ,fgd.material_name     --物料名称
    ,fgd.material_base_unit_code --库存名称
    ,fgd.biz_date        --销售日
    ,CAST(NVL(fgd.forecast_qty,0) AS float) AS forecast_qty
    ,fgd.forecast_version --版本
    ,fgd.source           --来源
    ,fgd.calc_date        --计算日
    ,GETDATE() AS etl_time
    ,1000 AS flag
FROM fgd
JOIN md
ON md.pos_store_id = fgd.pos_store_id
JOIN customer_product AS cu --限制为只取可开货物料
ON cu.customer_code = md.code
    AND cu.sap_code = fgd.material_code
;


