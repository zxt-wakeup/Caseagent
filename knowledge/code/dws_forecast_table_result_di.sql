--@exclude_input=alg_prd.ads_forecast_table_holiday_di
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd_dev.dwd_table_activity_ratio
--@exclude_input=alg_prd_dev.dwd_table_activity_ratio
--@exclude_input=alg_prd.ods_forecast_model_priority
--@exclude_input=alg_prd.dwd_forecast_table_model_di
--odps sql 
--********************************************************************--
--创建时间:2022-08-15 10:29:06
--创建者:孙文润
--所属主题:桌数预测
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
tb2_1 AS (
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
    WHERE a.ds = '${bizdate}'
    AND a.is_holiday_all = 1
    --AND a.store_code = '101213'
    --AND data_time IN ('20250501','20250502','20250503','20250504','20250505')
)
,tb2 AS (
    SELECT 
       store_code 
      ,'day' AS time_region
      ,data_time AS forecast_date
      ,IF(NVL(x_forecast_qty,0) = 0,forecast_qty,x_forecast_qty)*0.8 AS forecast_qty 
      ,'holiday_new_2' AS source
      ,'holiday_new_2' AS version
      ,'' AS calc_log
    FROM tb2_1 AS a 
    UNION ALL 
    SELECT 
       store_code 
      ,'night' AS time_region
      ,data_time AS forecast_date
      ,IF(NVL(x_forecast_qty,0) = 0,forecast_qty,x_forecast_qty)*0.2 AS forecast_qty 
      ,'holiday_new_2' AS source
      ,'holiday_new_2' AS version
      ,'' AS calc_log
    FROM tb2_1 AS a 
)
-- ,bf AS
--  (SELECT split_part(txzt_text,',',1)   AS hd_type
--       ,split_part(txzt_text,',',2,2) AS store_name
--       ,split_part(txzt_text,',',3,3) AS start_ds
--       ,split_part(txzt_text,',',4,4) AS end_ds
--       ,split_part(txzt_text,',',5,5) AS weight
--       ,split_part(txzt_text,',',6,6) AS is_er
--       ,row_number() 
--         OVER (PARTITION BY split_part(txzt_text,',',2,2) ORDER BY split_part(txzt_text,',',4,4) DESC) AS rn
--       ,st.store_code
-- FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
--               FROM alg_prd.src_forecast_table_marketing_df 
--              WHERE ds = '${bizdate}') AS a
-- JOIN cmdm.dim_pub_store_basic AS st
--   ON split_part(txzt_text,',',2,2) = st.store_name
--  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
-- WHERE split_part(txzt_text,',',6,6) = 'Y'
--   AND split_part(txzt_text,',',5,5) > 0.5
--   AND split_part(txzt_text,',',5,5) < 2.5)
,bf AS (
    select store_code,activity_ratio as weight,ds
    from alg_prd_dev.dwd_table_activity_ratio
    where ds = '20260402'
)
  
,tb AS
 (SELECT store_code,
         time_region,
         forecast_date,
         CAST(CASE
                WHEN forecast_date IN ('20260506') THEN 
                 NVL(forecast_qty, 0) * 0.8  
                ELSE
                 NVL(forecast_qty, 0) * 1
              END AS BIGINT) AS forecast_qty,
         calc_log,
         version,
         source
    FROM (SELECT b1.store_code,
                 b1.time_region,
                 b1.forecast_date,
                 b1.forecast_qty,
                 b1.source,
                 b1.version,
                 b1.calc_log,
                 ROW_NUMBER() OVER(PARTITION BY b1.store_code, b1.time_region, b1.forecast_date ORDER BY CAST(b2.priority AS BIGINT)) AS rn
            FROM (
                
                SELECT store_code,
                         time_region,
                         forecast_date,
                         forecast_qty,
                         source,
                         version,
                         calc_log
                 FROM alg_prd.dwd_forecast_table_model_di
                WHERE ds = '${bizdate}'
                  AND forecast_qty <> 0
                  --AND store_code = '101213'
                UNION ALL 
                SELECT store_code 
                      ,time_region
                      ,forecast_date
                      ,forecast_qty 
                      ,source
                      ,version
                      ,calc_log
                  FROM tb2
                     ) b1
            INNER JOIN (SELECT priority, source
                        FROM alg_prd.ods_forecast_model_priority
                       WHERE type = 'forecast_table') b2
              ON b1.source = b2.source) a
   WHERE a.rn = 1)

INSERT OVERWRITE TABLE alg_prd.dws_forecast_table_result_di PARTITION(ds = '${bizdate}')
SELECT a.store_code,
       a.time_region,
       a.forecast_date,
       CASE
         WHEN b.weight IS NOT NULL THEN
          CAST(ROUND(weight * a.forecast_qty, 0) AS INT)
         ELSE
          CAST(ROUND(a.forecast_qty, 0) AS INT)
       END AS forecast_qty,
       calc_log,
       version,
       a.source
FROM tb AS a
LEFT JOIN bf AS b
ON a.store_code = b.store_code
    AND a.forecast_date = b.ds
