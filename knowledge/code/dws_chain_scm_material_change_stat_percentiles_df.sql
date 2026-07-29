--odps sql 
--********************************************************************--
--create time:2025-10-16 14:14:58
--********************************************************************--

WITH details AS
 (SELECT a.shop_id,
        --  nvl(c.store_old_code,c.store_code) as store_code,
         b.store_name as shop_name,
        --  b.area_city_id,
         a.material_code,
         e.material_name,
         e.parent_category_name,
         a.busi_date AS ds,
         ABS(ROUND(a.change_amount, 2)) AS sale_quantity,
         a.material_unit_name,
         a.material_unit_code
    FROM argo_2.dws_chain_scm_material_change_record_df a
    JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
     AND b.pos_store_id = a.shop_id
    --  AND b.store_status_code = 0
     AND b.nation_code='CHN'
    -- left join argo_2.ads_algo_gyl_base_organization_day_df c
    -- ON c.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    -- AND c.pos_store_id = a.shop_id
    LEFT JOIN (
        SELECT 
        a.material_code,a.parent_category_name,b.material_name 
        FROM (SELECT *  from udi.ods_chain_scm_material_category_rel_df 
            WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df') 
            ) a
        LEFT JOIN (
            SELECT * from uds.ads_supply_scm_material_unit_conversion_view_df
            WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
        )b on a.material_code = b.material_code
        GROUP BY a.material_code,a.parent_category_name,b.material_name
    ) e ON e.material_code = a.material_code
   WHERE a.ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    )

    ,
base AS
 (SELECT shop_id,shop_name,material_code,material_name,parent_category_name,
        count(1) change_cnt,
        MIN(a.sale_quantity) sale_quantity_min,
        MAX(a.sale_quantity) sale_quantity_max,
        AVG(a.sale_quantity) sale_quantity_avg,
        PERCENTILE_APPROX(a.sale_quantity, 0.25) peak25,
        PERCENTILE_APPROX(a.sale_quantity, 0.50) peak50,
        PERCENTILE_APPROX(a.sale_quantity, 0.75) peak75,
        PERCENTILE_APPROX(a.sale_quantity, 0.89) peak90,
        PERCENTILE_APPROX(a.sale_quantity, 0.75) + 1.5 * (PERCENTILE_APPROX(a.sale_quantity, 0.75)-PERCENTILE_APPROX(a.sale_quantity, 0.25)) upper_whisker
    FROM details a
    GROUP BY shop_id,shop_name,material_code,material_name,parent_category_name
 ),
base2 as (
    SELECT a.*,
        if(upper_whisker>peak90,upper_whisker,peak90) as sales_threshold_1
        ,peak75 + 15 as sales_threshold_2
        ,IF(b.is_type IS NULL, 0, 1) AS is_new
    FROM base a
    LEFT JOIN argo_2.dws_algo_new_material_sale_trend_df b
    ON b.ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')
    AND b.pos_store_id = a.shop_id
    AND b.material_code = a.material_code
)


INSERT OVERWRITE TABLE argo_2.dws_chain_scm_material_change_stat_percentiles_df PARTITION (ds = '${bizdate}')
SELECT 
    shop_id as pos_store_id,
    shop_name as store_name,
    material_code,
    material_name,
    parent_category_name category_name,
    cast(change_cnt as INT) change_cnt,
    sale_quantity_max,
    sale_quantity_avg,
    peak50 median_q2,
    peak75 upper_quartile_q3,
    peak90 upper_quartile_90,
    upper_whisker,
    sales_threshold_1,
    sales_threshold_2,
    is_new
FROM 
base2

;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dws_chain_scm_material_change_stat_percentiles_df(
-- 	pos_store_id STRING,
-- 	 store_name STRING,
-- 	 material_code STRING,
-- 	 material_name STRING,
-- 	 category_name STRING,
-- 	 change_cnt INT,
-- 	 sale_quantity_max DOUBLE,
-- 	 sale_quantity_avg DOUBLE,
-- 	 median_q2 DOUBLE,
-- 	 upper_quartile_q3 DOUBLE,
-- 	 upper_quartile_90 DOUBLE,
-- 	 upper_whisker DOUBLE,
-- 	 sales_threshold_1 DOUBLE,
-- 	 sales_threshold_2 DOUBLE,
-- 	 is_new STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='包括计算30天最大销量和高低峰的阈值。') 
-- LIFECYCLE 37230;