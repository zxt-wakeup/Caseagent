--15
SELECT a.adb_time 
    ,SUM(FLOOR(b.forecast_qty))/COUNT(1) AS forecast_qty
    ,SUM(a.disperse_num)/COUNT(1) AS real_qty
    ,SUM(IF(FLOOR(b.forecast_qty)>a.disperse_num,FLOOR(b.forecast_qty)-a.disperse_num,0))/SUM(a.disperse_num) AS pdr
    ,SUM(IF(FLOOR(b.forecast_qty)<a.disperse_num,a.disperse_num-FLOOR(b.forecast_qty),0))/SUM(a.disperse_num) AS ndr
    ,SUM(ABS(a.disperse_num-FLOOR(b.forecast_qty)))/SUM(a.disperse_num) AS ddr
    ,SUM(IF(FLOOR(b.forecast_qty)-a.disperse_num>5 AND (FLOOR(b.forecast_qty)-a.disperse_num)/a.disperse_num>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.disperse_num-FLOOR(b.forecast_qty)>5 AND (a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.disperse_num-FLOOR(b.forecast_qty))>5 AND ABS(a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS c
FROM alg_prd.dwd_put_in_foundation_di AS a
LEFT JOIN alg_prd.dwd_forecast_time_share_table_model_di AS b
       ON a.store_code = b.store_code
      AND a.TIME = b.TIME
      AND a.capacity = b.capacity
      AND b.forecast_date = a.ds
      AND b.ds = 20240914
WHERE a.ds IN ('20240915','20240916','20240917')
GROUP BY a.adb_time 
;
SELECT a.adb_time 
      ,a.capacity
    ,SUM(FLOOR(b.forecast_qty))/COUNT(1) AS forecast_qty
    ,SUM(a.disperse_num)/COUNT(1) AS real_qty
    ,SUM(IF(FLOOR(b.forecast_qty)>a.disperse_num,FLOOR(b.forecast_qty)-a.disperse_num,0))/SUM(a.disperse_num) AS pdr
    ,SUM(IF(FLOOR(b.forecast_qty)<a.disperse_num,a.disperse_num-FLOOR(b.forecast_qty),0))/SUM(a.disperse_num) AS ndr
    ,SUM(ABS(a.disperse_num-FLOOR(b.forecast_qty)))/SUM(a.disperse_num) AS ddr
    ,SUM(IF(FLOOR(b.forecast_qty)-a.disperse_num>5 AND (FLOOR(b.forecast_qty)-a.disperse_num)/a.disperse_num>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.disperse_num-FLOOR(b.forecast_qty)>5 AND (a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.disperse_num-FLOOR(b.forecast_qty))>5 AND ABS(a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS c
FROM alg_prd.dwd_put_in_foundation_di AS a
LEFT JOIN alg_prd.dwd_forecast_time_share_table_model_di AS b
       ON a.store_code = b.store_code
      AND a.TIME = b.TIME
      AND a.capacity = b.capacity
      AND b.forecast_date = 20240915
      AND b.ds = 20240914
WHERE a.ds = '20240915'
GROUP BY a.adb_time 
      ,a.capacity
;
SELECT a.adb_time 
      ,a.time
    ,SUM(FLOOR(b.forecast_qty))/COUNT(1) AS forecast_qty
    ,SUM(a.disperse_num)/COUNT(1) AS real_qty
    ,SUM(IF(FLOOR(b.forecast_qty)>a.disperse_num,FLOOR(b.forecast_qty)-a.disperse_num,0))/SUM(a.disperse_num) AS pdr
    ,SUM(IF(FLOOR(b.forecast_qty)<a.disperse_num,a.disperse_num-FLOOR(b.forecast_qty),0))/SUM(a.disperse_num) AS ndr
    ,SUM(ABS(a.disperse_num-FLOOR(b.forecast_qty)))/SUM(a.disperse_num) AS ddr
    ,SUM(IF(FLOOR(b.forecast_qty)-a.disperse_num>5 AND (FLOOR(b.forecast_qty)-a.disperse_num)/a.disperse_num>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.disperse_num-FLOOR(b.forecast_qty)>5 AND (a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.disperse_num-FLOOR(b.forecast_qty))>5 AND ABS(a.disperse_num-FLOOR(b.forecast_qty))/a.disperse_num>0.2,1,0))/COUNT(1) AS c
FROM alg_prd.dwd_put_in_foundation_di AS a
LEFT JOIN alg_prd.dwd_forecast_time_share_table_model_di AS b
       ON a.store_code = b.store_code
      AND a.TIME = b.TIME
      AND a.capacity = b.capacity
      AND b.forecast_date = 20240915
      AND b.ds = 20240914
WHERE a.ds = '20240915'
GROUP BY a.adb_time 
      ,a.time
;




------合并
set odps.sql.hive.compatible=true;
WITH tb AS (
    SELECT 8 AS time,1 AS tt UNION ALL SELECT 9 AS time,1 AS tt UNION ALL SELECT 10 AS time,1 AS tt UNION ALL SELECT 11 AS time,1 AS tt  UNION ALL 
    SELECT 12 AS time,1 AS tt UNION ALL SELECT 13 AS time,1 AS tt UNION ALL SELECT 14 AS time,1 AS tt UNION ALL SELECT 15 AS time,1 AS tt  UNION ALL
    SELECT 17 AS time,1 AS tt UNION ALL SELECT 18 AS time,1 AS tt UNION ALL SELECT 19 AS time,1 AS tt UNION ALL SELECT 20 AS time,1 AS tt UNION ALL
    SELECT 21 AS time,1 AS tt UNION ALL SELECT 22 AS time,1 AS tt UNION ALL SELECT 23 AS time,1 AS tt UNION ALL SELECT 24 AS time,1 AS tt UNION ALL   
    SELECT 25 AS time,1 AS tt UNION ALL SELECT 26 AS time,1 AS tt UNION ALL SELECT 27 AS time,1 AS tt UNION ALL SELECT 28 AS time,1 AS tt UNION ALL
    SELECT 29 AS time,1 AS tt UNION ALL SELECT 30 AS time,1 AS tt UNION ALL SELECT 31 AS time,1 AS tt UNION ALL SELECT 16 AS time,1 AS tt
)
,hl_old AS (
    SELECT
  store_code,
  store_name,
  table_allowance,-- as 投放量,
  table_type,-- as 桌型,
  position,
from_unixtime(unix_timestamp(concat(ds, ' ', start_time_str), 'yyyyMMdd HH:mm')) as  start_time,
 from_unixtime(unix_timestamp(concat(ds, ' ', end_time_str), 'yyyyMMdd HH:mm')) as  end_time ,
  start_time_str,
  end_time_str ,
  time_slot,-- as 投放时间段,
  template_type,-- as 模板类型,
  total_table,-- as 总桌数参考,
  priority_level,-- as 会员等级,
  ds
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds = '20240901' 
)
,hl AS (
    SELECT 
    store_code,
    store_name,
    table_allowance,-- as 投放量,
    table_type,-- as 桌型,
    position, --大厅还是包间,
    SUBSTR(start_time_str,4,1) AS st,
    SUBSTR(end_time_str,4,1) AS en,
    CAST(IF(SUBSTR(start_time_str,0,2) < 8,SUBSTR(start_time_str,0,2)+24,SUBSTR(start_time_str,0,2)) AS BIGINT ) AS start_time_str,
    CAST(IF(SUBSTR(end_time_str,0,2) < 8,SUBSTR(end_time_str,0,2)+24,SUBSTR(end_time_str,0,2)) AS BIGINT ) AS end_time_str,
    ROUND(table_allowance/((unix_timestamp(end_time,'yyyy-MM-dd HH:mm:ss') - unix_timestamp(start_time,'yyyy-MM-dd HH:mm:ss'))/3600),1) AS xs_tfl
    ,'1' AS flog
    FROM hl_old
)
SELECT tb.time 
      ,hl.store_code
      ,hl.store_name
      ,CASE WHEN position = '包间' THEN '包间'
         WHEN table_type <= 4 THEN '2~4人桌'
         WHEN table_type <= 6 THEN '6人桌'
         WHEN table_type <= 8 THEN '8人桌'
         WHEN table_type > 8 THEN '8人以上桌'
       END AS position
      ,ROUND(SUM(IF(st = 3 OR en = 3,hl.xs_tfl/2,hl.xs_tfl)),1) AS xs_tfl
      ,SUM(hl.table_allowance) AS table_allowance -- as 投放量,
FROM tb
JOIN hl
  ON tb.time >= hl.start_time_str
 AND tb.time <= hl.end_time_str
 AND tb.tt = hl.flog
 AND hl.store_name = '北京七十七店'
GROUP BY tb.time 
      ,hl.store_code
      ,hl.store_name
      ,CASE WHEN position = '包间' THEN '包间'
         WHEN table_type <= 4 THEN '2~4人桌'
         WHEN table_type <= 6 THEN '6人桌'
         WHEN table_type <= 8 THEN '8人桌'
         WHEN table_type > 8 THEN '8人以上桌'
       END
 ;