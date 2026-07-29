--odps sql 
--********************************************************************--
--创建时间:2025-07-09 10:39:06
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH 
peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
        ,week_day
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds= '${today-1}'
    --ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') = '${today}'
)
,peak_dates_all as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
        ,week_day
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds>= '${biz_14}'
    and ds<='${today}'
    --ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${biz_14}'
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') <= '${today}'
    GROUP BY REPLACE(SUBSTR(use_date, 1, 10), '-', ''),date_attribute,festival_holiday,week_day
)
,
time_no_5 as (
select     store_code,
    store_name,
    time_frame,
    holiday_note,
    buss_table_num_total_mainland,
    adb_time,
    p.week_day
FROM uds.ads_trd_assess_time_split_report_mi t
    LEFT JOIN peak_dates_all p 
    on t.adb_time = p.use_date
  WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
    AND ms >= '202506'          -- 月份筛选
    and adb_time <= '${today}'
)
,time_frame_data AS (
  SELECT
    store_code,
    store_name,
    time_frame,
    holiday_note,
    -- 计算每个时段的总营业桌数
    SUM(buss_table_num_total_mainland) AS sum_timeframe_tables,
    -- 计算每个门店工作日类型的总营业桌数
    SUM(SUM(buss_table_num_total_mainland)) OVER (
      PARTITION BY store_code, holiday_note
    ) AS total_holiday_tables
    from time_no_5
    where week_day <>'星期五'
   -- p.week_day
--   FROM uds.ads_trd_assess_time_split_report_mi t
--     -- LEFT JOIN peak_dates p 
--     -- on t.adb_time = p.use_date
--   WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
--     AND ms >= '202506'          -- 月份筛选
   -- and p.week_day <> '星期五'
  GROUP BY store_code, store_name, holiday_note, time_frame
  --,p.week_day
)

,
time_frame as (
SELECT
  store_code,
  store_name,   
  time_frame,
  holiday_note,
  sum_timeframe_tables,
  total_holiday_tables,
  '${today}' as today,
  -- 计算时段占比（保留4位小数）
  ROUND(sum_timeframe_tables * 1.0 / NULLIF(total_holiday_tables, 0), 4) AS timeframe_ratio
FROM time_frame_data
--where store_code = '130006'
ORDER BY store_code, holiday_note, time_frame
)

,
 invalid_stores AS (
  -- 按门店汇总20250703的real_qty，并过滤出总量<5的无效门店
  SELECT store_code
  FROM alg_prd.ads_forecast_table_evaluation_di
  WHERE ds = '${today-1}'
    AND model = 'final'
    AND forecast_qty IS NOT NULL
  GROUP BY store_code
  HAVING SUM(real_qty) < 5
)

,table_fac as (
    SELECT 
  store_code,
  --SUM(real_qty) AS real_qty,  -- 按分组聚合真实销量
  adb_time,
  sum(forecast_qty) as forecast_qty,
  ds
FROM alg_prd.ads_forecast_table_evaluation_di
WHERE ds = '${today}'
  AND model = 'final'
  AND forecast_qty IS NOT NULL
  -- 排除无效门店
  AND store_code NOT IN (SELECT store_code FROM invalid_stores)
-- 保持原始分组逻辑
GROUP BY store_code, adb_time, ds
)



,way_one as (
    select 
  a.store_code,
  store_name,
  time_frame,
  holiday_note,
  sum_timeframe_tables,
  total_holiday_tables,
  timeframe_ratio,
  forecast_qty,
  ceil(timeframe_ratio * forecast_qty) as fore_time_qty,
  p.use_date as adb_time,
  p.week_day as today_week_day,
  '1' AS source_flag
from time_frame a
left join table_fac b 
on a.store_code = b.store_code 
left join peak_dates p
on a.today = p.use_date
WHERE 
  (p.date_attribute = 2 AND holiday_note = '工作日')  -- date_attribute=2时筛选工作日
  OR (p.date_attribute = 1 AND holiday_note = '节假日') -- date_attribute=1时筛选非工作日
)

, peak_dates1 as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
        ,week_day
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds= '${today}'
    --ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${biz_7}' 
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') <= '${today}'
)

,
time_frame_data1 AS (
  SELECT
    store_code,
    store_name,
    time_frame,
    holiday_note,
    adb_time,
    -- 计算每个时段的总营业桌数
    SUM(buss_table_num_total_mainland) AS sum_timeframe_tables,
    -- 计算每个门店工作日类型的总营业桌数
    SUM(SUM(buss_table_num_total_mainland)) OVER (
      PARTITION BY store_code, holiday_note,adb_time
    ) AS total_holiday_tables
  FROM uds.ads_trd_assess_time_split_report_mi
  WHERE adb_time >= '${biz_7}'  -- 取过去7天数据
    AND ms >= '202506'          -- 月份筛选
    and adb_time < '${today}'
  GROUP BY store_code, store_name, holiday_note, time_frame,adb_time
)

,
time_frame1 as (
SELECT
  store_code,
  store_name,
  time_frame,
  holiday_note,
  sum_timeframe_tables,
  total_holiday_tables,
  '${today}' as today,
  adb_time,
  b.week_day,
  -- 计算时段占比（保留4位小数）
  ROUND(sum_timeframe_tables * 1.0 / NULLIF(total_holiday_tables, 0), 4) AS timeframe_ratio
FROM time_frame_data1 a
left join peak_dates1 b
on a.adb_time = b.use_date
--where store_code = '130006'
ORDER BY store_code, holiday_note, time_frame
)

,
 invalid_stores1 AS (
  -- 按门店汇总20250703的real_qty，并过滤出总量<5的无效门店
  SELECT store_code
  FROM alg_prd.ads_forecast_table_evaluation_di
  WHERE ds = '${today-1}'
    AND model = 'final'
    AND forecast_qty IS NOT NULL
  GROUP BY store_code
  HAVING SUM(real_qty) < 5
)

,table_fac1 as (
    SELECT 
  store_code,
  --SUM(real_qty) AS real_qty,  -- 按分组聚合真实销量
  adb_time,
  sum(forecast_qty) as forecast_qty,
  b.week_day,
  ds
FROM alg_prd.ads_forecast_table_evaluation_di a
left join peak_dates1 b
on a.adb_time = b.use_date
WHERE ds = '${today}'
  AND model = 'final'
  AND forecast_qty IS NOT NULL
  -- 排除无效门店
  AND store_code NOT IN (SELECT store_code FROM invalid_stores1)

GROUP BY store_code, adb_time, ds,  b.week_day
)


,way_two as (
    select 
  a.store_code,
  store_name,
  time_frame,
  holiday_note,
  sum_timeframe_tables,
  total_holiday_tables,
  timeframe_ratio,
  forecast_qty,
  ceil(timeframe_ratio * forecast_qty) as fore_time_qty,
  b.today as adb_time,
  a.week_day as today_week_day,
  '2' AS source_flag
from table_fac1 a
left join time_frame1 b  
on a.store_code = b.store_code 
and a.week_day = b.week_day
where a.store_code is not null 
)
INSERT OVERWRITE TABLE alg_prd.ads_algo_two_way_timepart_weekday_forecast PARTITION (ds = '${today}')
SELECT 
    store_code,
    store_name,
    time_frame,
    holiday_note,
    sum_timeframe_tables,
    total_holiday_tables,
    timeframe_ratio,
    forecast_qty,
    fore_time_qty,
    -- 统一日期字段：非周五用use_date，周五用adb_time
adb_time,
    today_week_day,
    source_flag
FROM (
    -- 合并两个来源的数据
    SELECT 
        store_code, store_name, time_frame, holiday_note,
        sum_timeframe_tables, total_holiday_tables, timeframe_ratio,
        forecast_qty, fore_time_qty,
        adb_time,  -- way_one没有adb_time
        today_week_day,
        source_flag
    FROM way_one
    
    UNION ALL
    
    SELECT 
        store_code, store_name, time_frame, holiday_note,
        sum_timeframe_tables, total_holiday_tables, timeframe_ratio,
        forecast_qty, fore_time_qty, 
        adb_time,
        today_week_day,
        source_flag
    FROM way_two
) combined
WHERE 
    -- 按条件过滤：周五用way_two，其他用way_one
    (today_week_day = '星期五' AND source_flag = '2')
    OR (today_week_day <>'星期五' AND source_flag = '1');
 ;


--   CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_two_way_timepart_weekday_forecast(
--             store_code STRING COMMENT '门店编码',
--             store_name STRING COMMENT '门店名称',
--             time_frame STRING COMMENT '时段',
--             holiday_note string COMMENT '节假日类型',
--             sum_timeframe_tables DOUBLE COMMENT '当天分时段桌数',     
--             total_holiday_tables DOUBLE COMMENT '当天日期求和',
--             timeframe_ratio DOUBLE COMMENT '分时段桌数比例',  
--             forecast_qty DOUBLE COMMENT '预测桌数',   
--             fore_time_qty DOUBLE COMMENT '分时段预测桌数', 
--             adb_time STRING  COMMENT '使用的历史数据的日期',
--             today_week_day  STRING  COMMENT '今天是周几',
--             source_flag STRING COMMENT '计算使用的方法'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='相同属性日期-分时段桌数预测，两种方法结合');



-- with fore_table as (
-- SELECT
--   store_code,
--   store_name,
--   time_frame,
--   holiday_note,
--   sum_timeframe_tables,
--   total_holiday_tables,
--   timeframe_ratio,
--   forecast_qty,
--   fore_time_qty,
--   adb_time,
--   ds
--  FROM alg_prd.ads_algo_two_way_timepart_weekday_forecast
--  WHERE ds >= '20250713'

-- )
-- ,hist_table as (
--    SELECT
--     store_code,
--     store_name,
--     time_frame,
--     adb_time,
--     holiday_note,
--     -- 计算每个时段的总营业桌数
--     buss_table_num_total_mainland

--   FROM uds.ads_trd_assess_time_split_report_mi
--   WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
--     AND ms >= '202506'         -- 月份筛选
-- )

-- ,merge_date as (
-- select   
-- a.store_code,
--   a.store_name,
--   a.time_frame,
--   a.holiday_note,
--   forecast_qty,
--   a.fore_time_qty,
--   a.ds,
--   b.buss_table_num_total_mainland,
--   b.adb_time 
--   from fore_table a
--   left join hist_table b 
--   on a.store_code = b.store_code 
--   and a.time_frame = b.time_frame
--   and a.ds  = b.adb_time
-- )

-- ,
-- result as ( 
-- select 
--     store_code,
--     store_name,
--     time_frame,
--     holiday_note,
--     forecast_qty,
--     fore_time_qty,
--     ds,
--     buss_table_num_total_mainland as real_qty,
--     adb_time,
--     ABS(fore_time_qty-buss_table_num_total_mainland)/buss_table_num_total_mainland as assess_rate,
--     ABS(fore_time_qty-buss_table_num_total_mainland) as assess_num
-- from merge_date
-- )
-- ,buckets AS (
--   SELECT
--     CASE
--       WHEN assess_rate < 0.02 THEN '[0.00, 0.02)'
--       WHEN assess_rate < 0.04 THEN '[0.02, 0.04)'
--       WHEN assess_rate < 0.06 THEN '[0.04, 0.06)'
--       WHEN assess_rate < 0.08 THEN '[0.06, 0.08)'
--       WHEN assess_rate < 0.10 THEN '[0.08, 0.10)'
--       WHEN assess_rate < 0.12 THEN '[0.10, 0.12)'
--       WHEN assess_rate < 0.14 THEN '[0.12, 0.14)'
--       WHEN assess_rate < 0.16 THEN '[0.14, 0.16)'
--       WHEN assess_rate < 0.18 THEN '[0.16, 0.18)'
--       WHEN assess_rate < 0.20 THEN '[0.18, 0.20)'
--       WHEN assess_rate < 0.22 THEN '[0.20, 0.22)'
--       WHEN assess_rate < 0.24 THEN '[0.22, 0.24)'
--       WHEN assess_rate < 0.26 THEN '[0.24, 0.26)'
--       WHEN assess_rate < 0.28 THEN '[0.26, 0.28)'
--       WHEN assess_rate <= 0.30 THEN '[0.28, 0.30]'  -- 包含0.30
--       ELSE '>0.30'
--     END AS rate_bucket
--   FROM result
--   WHERE assess_rate IS NOT NULL
-- ),
-- bucketed_data AS (
--   SELECT 
--     rate_bucket,
--     COUNT(*) AS record_count
--   FROM buckets
--   GROUP BY rate_bucket  -- 使用列名而非位置引用
-- )

-- -- 确保所有区间都显示
-- SELECT 
--   bucket.range AS rate_bucket,
--   COALESCE(bucketed_data.record_count, 0) AS record_count
-- FROM (
--   SELECT '[0.00, 0.02)' AS range, 1 AS sort_order
--   UNION SELECT '[0.02, 0.04)', 2
--   UNION SELECT '[0.04, 0.06)', 3
--   UNION SELECT '[0.06, 0.08)', 4
--   UNION SELECT '[0.08, 0.10)', 5
--   UNION SELECT '[0.10, 0.12)', 6
--   UNION SELECT '[0.12, 0.14)', 7
--   UNION SELECT '[0.14, 0.16)', 8
--   UNION SELECT '[0.16, 0.18)', 9
--   UNION SELECT '[0.18, 0.20)', 10
--   UNION SELECT '[0.20, 0.22)', 11
--   UNION SELECT '[0.22, 0.24)', 12
--   UNION SELECT '[0.24, 0.26)', 13
--   UNION SELECT '[0.26, 0.28)', 14
--   UNION SELECT '[0.28, 0.30]', 15
--   UNION SELECT '>0.30', 16
-- ) bucket
-- LEFT JOIN bucketed_data 
--   ON bucket.range = bucketed_data.rate_bucket
-- ORDER BY bucket.sort_order;



