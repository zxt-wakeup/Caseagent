--odps sql 
--********************************************************************--
--创建时间:2025-03-17 19:34:06
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH details AS
 (SELECT a.shop_id,
         b.store_code,
         a.shop_name,
         b.area_city_id,
         a.material_code,
         e.material_name,
         e.category_name,
         a.busi_date AS ds,
         ABS(ROUND(a.change_amount, 2)) AS sale_quantity,
         a.material_unit_name,
         a.material_unit_code,
         IF(d.is_type IS NULL, 0, 1) AS is_new
    FROM alg_prd.dws_chain_scm_material_change_record_df a
    JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT('cmdm.dim_pub_store_basic')
     AND b.pos_store_id = a.shop_id
     AND b.store_status_code = 0
     AND b.store_type = '大陆'
    LEFT JOIN alg_prd.dws_algo_new_material_sale_trend_df d
      ON d.ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df')
     AND d.pos_store_id = a.shop_id
     AND d.material_code = a.material_code
    LEFT JOIN (
        SELECT 
        a.material_code,a.category_name,b.material_name 
        FROM (SELECT *  from udi.ods_chain_scm_material_category_rel_df 
            WHERE ds = MAX_PT ('udi.ods_chain_scm_material_category_rel_df') 
                AND category_name like '%酒%'
            ) a
        LEFT JOIN (
            SELECT * from uds.ads_supply_scm_material_unit_conversion_view_df
            WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
        )b on a.material_code = b.material_code
        GROUP BY a.material_code,a.category_name,b.material_name 
    ) e ON e.material_code = a.material_code
   WHERE a.ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND a.busi_date >= '${T-60}'
     AND a.busi_date <= '${T-1}' and e.category_name like '%酒%'
    ),
base AS
 (SELECT shop_id,shop_name,material_code,material_name,
        count(1) change_cnt,
        MIN(a.sale_quantity) sale_quantity_min,
        MAX(a.sale_quantity) sale_quantity_max,
        AVG(a.sale_quantity) sale_quantity_avg,
        PERCENTILE_APPROX( a.sale_quantity, 0.25) peak25,
        PERCENTILE_APPROX( a.sale_quantity, 0.50) peak50,
        PERCENTILE_APPROX( a.sale_quantity, 0.75) peak75,
        PERCENTILE_APPROX( a.sale_quantity, 0.90) peak90,
        PERCENTILE_APPROX( a.sale_quantity, 0.75) + 1.5 * (PERCENTILE_APPROX( a.sale_quantity, 0.75)-PERCENTILE_APPROX( a.sale_quantity, 0.25)) whisker
    FROM details a
    GROUP BY shop_id,shop_name,material_code,material_name
 ),
 base2 as (
    SELECT *,
        if(whisker>peak90,whisker,peak90) as sales_threshold_1
        ,peak75 + 15 as threshold_2
    FROM base 
    WHERE sale_quantity_max > peak75 + 15
    and sale_quantity_max / if(whisker>peak90,whisker,peak90) >3
)


SELECT 
    -- shop_id,material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    *
FROM
    alg_prd.dws_chain_scm_material_change_record_df a 
LEFT JOIN base2 b
ON a.shop_id=b.shop_id and a.material_code=b.material_code
WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
AND change_type = 'REDUCE_SALE'
AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
AND (ABS(NVL(change_amount,0))/sales_threshold_1<=3 
or ABS(NVL(change_amount,0))>=threshold_2)
-- GROUP BY 
--     a.shop_id,a.material_code

;
SELECT 
    count(1)
FROM 
(
    SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN 
    (select * from 
        alg_prd_dev.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('alg_prd_dev.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%'
    ) b
    ON a.shop_id = b.shop_id and a.material_code=b.material_code
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(20250317,'yyyymmdd'),-1,'mm')
    -- AND ABS(NVL(change_amount,0))/b.sales_threshold_1>3 
    -- AND ABS(NVL(change_amount,0))>b.sales_threshold_2
    AND (b.material_code is NULL 
        OR ABS(NVL(change_amount,0))/b.sales_threshold_1<=3 
        OR ABS(NVL(change_amount,0))<=b.sales_threshold_2)
    GROUP BY 
        a.shop_id,a.material_code
)t where material_code='4002402'

--1174900
SELECT 
    count(1)
FROM 
(
    SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(20250317,'yyyymmdd'),-1,'mm')
    GROUP BY 
        a.shop_id,a.material_code
)t --where material_code='4002402'