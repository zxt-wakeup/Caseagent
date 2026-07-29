--odps sql 
--********************************************************************--
--创建时间:2023-08-31 11:10:26
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（菜品销量点击率预测）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

set odps.sql.type.system.odps2 = true;

WITH tb1 AS (
    SELECT store_code
          ,SUM(forecast_qty) AS forecast_qty
          ,ds AS forecast_date
          ,2 AS rn
        FROM alg_prd.ads_forecast_table_evaluation_di
        WHERE ds >= '${bizdate}' 
          AND model = 'final' 
        GROUP BY store_code,ds
),tb2_1 AS (
    SELECT a.data_time
          ,a.store_code
          ,b.store_name
          ,a.is_calendar_type_name
          ,a.is_calendar_type
          ,a.is_calendar_period
          ,a.is_calendar_day
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_qty ELSE a.gf_qty END AS x_forecast_qty
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_ro ELSE a.gf_ro END AS xs
          ,a.forecast_qty
          ,a.gf_real_qty
          ,a.df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di AS a
    LEFT JOIN cmdm.dim_pub_store_basic AS b
           ON a.store_code = b.store_code
           AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE a.ds = 20250429
    AND a.is_holiday_all = 1
    --AND data_time IN ('20250501','20250502','20250503','20250504','20250505')
)
,tb2 AS (
    SELECT 
       store_code 
      ,data_time AS forecast_date
      ,IF(NVL(x_forecast_qty,0) = 0,forecast_qty,x_forecast_qty) AS forecast_qty
      ,1 AS rn
FROM tb2_1 AS a 
)
,z_fo AS (
    SELECT store_code
      ,forecast_date
      ,forecast_qty
      ,rn
      ,row_number() OVER (PARTITION BY store_code, forecast_date ORDER BY rn ASC) AS rnk
FROM (
    SELECT store_code,forecast_date,CAST(forecast_qty AS DOUBLE) AS forecast_qty,rn FROM tb1
    UNION ALL
    SELECT store_code,forecast_date,CAST(forecast_qty AS DOUBLE) AS forecast_qty,rn FROM tb2
    )
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION(ds = '${bizdate}' ,source = 'lgbm_stats')
SELECT 
    ratio.store_code,
    ratio.dish_unicode,
    ratio.forecast_date,
    ratio.forecast_ratio * qty.forecast_qty as forecast_qty,
    CONCAT('菜品销量点击率预测特征:','forecast_ratio:',ratio.forecast_ratio,'table_forecast_qty:',qty.forecast_qty) as calc_log,
    ratio.version
FROM (
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        fit_ro AS forecast_ratio
        ,version
    FROM alg_prd.ods_forecast_dish_sale_ratio_statistics_di 
    WHERE ds = '${bizdate}'  
    --AND store_code = '100644'
    ) ratio 
-- 桌数销量数据
LEFT JOIN (
        SELECT store_code
              ,forecast_date
              ,forecast_qty
              ,rn
        FROM z_fo
        WHERE rnk = 1
    ) qty
ON ratio.store_code = qty.store_code
AND ratio.forecast_date = qty.forecast_date
;
