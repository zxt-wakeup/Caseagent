--@exclude_input=argo_2.dwd_small_start_inventory_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--odps sql 
--********************************************************************--
--create time:2025-11-09 12:01:34
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- create table if not EXISTS argo_2.ads_forecast_dish_sale_data_df(
--     store_code STRING COMMENT '门店ID',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     stock_unit STRING COMMENT '库存名称',
--     biz_date STRING COMMENT '销售日',
--     forecast_qty FLOAT COMMENT '预测量',
--     forecast_version STRING COMMENT '版本',
--     `source` STRING COMMENT '来源',
--     calc_date STRING COMMENT '计算日',
--     etl_time STRING COMMENT '数据时间',
--     flag INT,
--     pos_store_id STRING COMMENT 'pos门店ID'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品销量预测数据_自动开货_物料级别汇总');


WITH tb AS (
    SELECT a.pos_store_id
        ,a.store_code
        ,b.material_code
        ,a.cur_day
        ,a.weight
        ,2 AS flog
    FROM (
        SELECT pos_store_id
            ,store_code
            ,cur_day
            ,weight
            ,code AS parent_category_id
            ,'1' AS flog
        FROM argo_2.dwd_forecast_store_manual_df 
        WHERE ds = '${bizdate}'
            AND type = 'material_type'
    ) AS a
    JOIN (
        SELECT parent_category_id
            ,material_code
            ,'1' AS flog
        FROM argo_2.dwd_jxc_material_grading_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
    ) AS b
    ON a.flog = b.flog
        AND a.parent_category_id = b.parent_category_id
    UNION ALL 
    SELECT a.pos_store_id
        ,a.store_code
        ,b.material_code
        ,a.cur_day
        ,a.weight
        ,1 AS flog
    FROM (
        SELECT pos_store_id,
            store_code
            ,cur_day
            ,weight
            ,code AS material_code
            ,'1' AS flog
        FROM argo_2.dwd_forecast_store_manual_df
        WHERE ds = '${bizdate}'
        AND type = 'material'
    ) AS a
    JOIN (
        SELECT parent_category_id
            ,material_code
            ,'1' AS flog
        FROM argo_2.dwd_jxc_material_grading_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
    ) AS b
    ON a.flog = b.flog
        AND a.material_code = b.material_code
)
,tb1 AS (
    SELECT cur_day
        ,weight
        ,pos_store_id
        ,store_code
        ,material_code
        ,flog
        ,row_number() OVER (PARTITION BY pos_store_id,cur_day,material_code ORDER BY flog ASC) AS rn
    FROM tb
    WHERE cur_day >= '${bizdate}'
)
,tb2 AS (
    SELECT pos_store_id
        ,store_code
        ,material_code
        ,cur_day
        ,weight
    FROM tb1
    WHERE rn = 1
)
INSERT OVERWRITE TABLE argo_2.ads_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}')
SELECT store_code           --门店编码 
      ,material_code        --物料编码
      ,MAX(material_name) AS material_name     --物料名称
      ,material_base_unit_code AS stock_unit   --库存名称
      ,biz_date             --销售日
      ,CAST(SUM(IF(forecast_qty<=0,0.01,forecast_qty)) AS FLOAT) AS forecast_qty       --预测量
      ,MAX(forecast_version)     --版本
      ,MAX(source)               --来源
      ,MAX(calc_date)            --计算日
      ,GETDATE() AS etl_time
      ,CAST(SUM(flag) AS INT)
      ,pos_store_id
FROM (
    SELECT a.pos_store_id
        ,a.store_code         
        ,a.material_code     
        ,a.material_name     
        ,material_base_unit_code
        ,a.biz_date    
        ,NVL(tb2.weight,1) * forecast_qty AS forecast_qty
        ,a.forecast_version 
        ,a.source           
        ,a.calc_date
        ,a.flag       
    FROM (
        select *
        from argo_2.dwd_forecast_dish_sale_data_df
        WHERE ds = '${bizdate}'
    ) AS a
    LEFT JOIN tb2
    ON a.pos_store_id = tb2.pos_store_id
        AND a.material_code = tb2.material_code
        AND a.biz_date = tb2.cur_day  
) a
where NOT EXISTS(
    select 1
    from argo_2.dwd_small_start_inventory_df xlt
    where ds = max_pt('argo_2.dwd_small_start_inventory_df')
    and a.pos_store_id = xlt.shop_id
    and a.material_code = xlt.material_code
)
GROUP BY pos_store_id
    ,store_code            
    ,material_code            
    ,material_base_unit_code
    ,biz_date             
;

----小料台物料造数据

WITH tb AS (
    SELECT replace(SUBSTR(use_date,1,10),'-','') AS use_date
      ,date_attribute
        ,1 AS fl
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    AND replace(SUBSTR(use_date,1,10),'-','') >= '${today}'
    AND replace(SUBSTR(use_date,1,10),'-','') <= '${today_7}'
)
,tb2 AS (
    SELECT
        a.shop_id as pos_store_id,
        st.store_code,
        a.material_code,
        material_unit_code,
        re_low_table2,
        re_top_table2,
        1 AS fl
    FROM (
        select *
        from argo_2.dwd_small_start_inventory_df
        WHERE ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
    ) AS a 
    JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st  
    ON a.shop_id = st.pos_store_id
        AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)

INSERT INTO argo_2.ads_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}')
SELECT
    a.store_code,
    a.material_code,
    '' AS material_name,
    material_unit_code AS stock_unit,
    b.use_date AS biz_date,
    CAST(NVL(IF(IF(b.date_attribute = 1,a.re_top_table2,a.re_low_table2)<=0,0.01
        ,IF(b.date_attribute = 1,a.re_top_table2,a.re_low_table2)),0.01) AS FLOAT ) AS forecast_qty,
    'sm' AS forecast_version,
    'sm' AS source,
    '${today}' AS calc_date,
    GETDATE() AS etl_time,
    222 AS flag
    ,a.pos_store_id
FROM tb2 AS a 
JOIN tb AS b
ON a.fl = b.fl
-- WHERE NOT EXISTS(
--     SELECT 1
--     FROM argo_2.ads_forecast_dish_sale_data_df AS t
--     WHERE t.ds = '${bizdate}'
--     AND a.pos_store_id = t.pos_store_id
--     AND a.material_code = t.material_code
-- )
;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_forecast_dish_sale_data_df(
--     pos_store_id STRING COMMENT 'pos门店id',
-- 	store_code STRING COMMENT '门店ID',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     stock_unit STRING COMMENT '库存名称',
--     biz_date STRING COMMENT '销售日',
--     forecast_qty FLOAT COMMENT '预测量',
--     forecast_version STRING COMMENT '版本',
--     `source` STRING COMMENT '来源',
--     calc_date STRING COMMENT '计算日',
--     etl_time STRING COMMENT '数据时间',
--     flag INT
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 `type` STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品销量预测数据_自动开货_物料级别');


INSERT OVERWRITE TABLE argo_2_dev.dwd_forecast_dish_sale_data_df PARTITION (ds,type)
SELECT
    pos_store_id,
    store_code,
    material_code,
    material_name,
    material_base_unit_code as stock_unit,
    biz_date,
    cast(forecast_qty as float) as forecast_qty,
    forecast_version,
    source,
    calc_date,
    etl_time,
    flag,
    '${bizdatehh}' AS ds,
    type
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds = '${bizdate}'
;