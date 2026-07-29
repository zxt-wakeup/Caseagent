--odps sql 
--********************************************************************--
--创建时间:2025-03-14 11:17:00
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
TO_CHAR(data_time,'yyyymmdd') dt,
SUM(forecast_qty) forecast_qty,
SUM(real_qty) real_qty
from alg_prd.ads_forecast_table_evaluation_all_di
where ds>='20250301' AND ds<='20250309'
 and TO_CHAR(data_time,'yyyymmdd')>='20250301'
 and TO_CHAR(data_time,'yyyymmdd')<='20250309'
 and model_name='final' and calc_date_t=1
 GROUP BY TO_CHAR(data_time,'yyyymmdd');


SELECT 
TO_CHAR(data_time,'yyyymmdd') dt,*
from alg_prd.ads_forecast_table_evaluation_all_di
where ds>='20250301' AND ds<='20250309'
 and TO_CHAR(data_time,'yyyymmdd')='20250308'AND store_code='114948'
 and model_name='final' and calc_date_t=1;

--- 1. 20250308到底用的是哪个数据
SELECT 
*
from alg_prd.ads_forecast_table_evaluation_all_di
where ds>='20250301' AND ds<='20250309'
 and TO_CHAR(data_time,'yyyymmdd')='20250308'
 and model_name='final' and calc_date_t=0 AND store_code='114948';
-- GROUP BY source ORDER BY cnt DESC;


SELECT *
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = '20250307' AND source='holiday' AND store_code='114948';

SELECT * FROM 
alg_prd.dws_forecast_table_result_di
WHERE ds = '20250307'  AND store_code='114948';

-- 确认桌数预测系数
SELECT SUM(table_num_max) table_num_max ,
    SUM(fcst_table_num) fcst_table_num,
    SUM(actl_table_num) actl_table_num,
       SUM(fcst_table_num)/SUM(table_num_max) fcst_ratio
  FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df a
 WHERE a.ds = '20250309'
   AND a.fcst_ds = '20250308' ;


-- 高峰参考桌数242

select * 
from
alg_prd.ads_store_table_min_max 
where ds = '20250308' and store_code = '114948';


WITH details AS
 (SELECT a.store_code,
         a.ds,
         b.weekday,
         b.is_weekend,
         b.is_holiday,
         b.is_working_day,
         b.holiday_tag,
         d.city_id,
         a.forecast_qty,
         a.real_qty
    FROM (SELECT a.store_code,
                 a.ds,
                 SUM(a.forecast_qty) AS forecast_qty,
                 SUM(a.real_qty) AS real_qty
            FROM alg_prd.ads_forecast_table_evaluation_di a
           WHERE a.ds >= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 50),
                                 'yyyymmdd')
             AND a.ds <= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 1),
                                 'yyyymmdd')
             AND a.model = 'final'
           GROUP BY a.store_code, a.ds) a
    LEFT JOIN (SELECT a.date_key AS ds,
                     a.month_of_year AS month,
                     a.day_of_week AS weekday,
                     CASE
                       WHEN a.is_holiday = 1 THEN
                        8
                       WHEN a.holiday_tag = '节前一天' OR
                            a.other_holiday_tag = '节前一天' THEN
                        5
                       WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
                        0
                       WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
                        a.day_of_week
                       WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
                        a.day_of_week
                       ELSE
                        0
                     END AS day_type,
                     a.is_weekend,
                     a.is_holiday,
                     a.is_working_day,
                     a.holiday_tag
                FROM alg_prd.dim_date a
               WHERE a.date_key >= '20240101') b
      ON b.ds = a.ds
    LEFT JOIN cmdm.dim_pub_store_basic_lite c
      ON c.ds = TO_CHAR(DATE_SUB(GETDATE(), 1), 'yyyymmdd')
     AND c.store_code = a.store_code
    LEFT JOIN udi.ods_supply_td_shop_df d
      ON d.ds = MAX_PT('udi.ods_supply_td_shop_df')
     AND d.store_name = c.store_name),
base AS
 (SELECT a.store_code,
         a.ds,
         a.weekday,
         a.real_qty AS table_num,
         ROW_NUMBER() OVER(PARTITION BY a.store_code, a.weekday ORDER BY a.ds DESC) AS rn
    FROM details a
   WHERE a.is_holiday = 0
     AND a.holiday_tag IS NULL
     AND (a.ds < '20250120' OR a.ds > '20250209')),
base2 AS
 (SELECT a.store_code,
         a.ds,
         a.weekday,
         a.table_num,
         ROW_NUMBER() OVER(PARTITION BY a.store_code ORDER BY a.table_num DESC) AS rn2,
         ROW_NUMBER() OVER(PARTITION BY a.store_code ORDER BY a.table_num) AS rn3
    FROM base a
   WHERE a.rn <= 2)

SELECT 
    SUM(table_num_max) table_num_max
FROM 
(SELECT a.store_code,
       CAST(ROUND(SUM(IF(a.rn3 <= 8, a.table_num, 0)) /
                  SUM(IF(a.rn3 <= 8, 1, 0)),
                  0) AS INT) AS table_num_min,
       CAST(ROUND(SUM(IF(a.rn2 <= 6, a.table_num, 0)) /
                  SUM(IF(a.rn2 <= 6, 1, 0)),
                  0) AS INT) AS table_num_max
  FROM base2 a
 GROUP BY a.store_code) t 
--   where store_code='114948'

-- CAST(ROUND(SUM(IF(a.rn3 <= 8, a.table_num, 0)) /
--                   SUM(IF(a.rn3 <= 8, 1, 0)),
--                   0) AS INT) AS table_num_min,
--        CAST(ROUND(SUM(IF(a.rn2 <= 6, a.table_num, 0)) /
--                   SUM(IF(a.rn2 <= 6, 1, 0)),
--                   0) AS INT) AS table_num_max