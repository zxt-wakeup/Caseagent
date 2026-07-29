--odps sql 
--********************************************************************--
--创建时间:2025-07-09 19:09:31
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with time_frame_data AS (
  SELECT
    store_code,
    store_name,
    adb_time,
    time_frame,
    -- 计算每个时段的总营业桌数
    nvl(buss_table_num_total_mainland,0) as buss_table_num_total_mainland, 
    --SUM(buss_table_num_total_mainland) AS sum_timeframe_tables,
    -- 计算每个门店工作日类型的总营业桌数
    SUM(SUM(buss_table_num_total_mainland)) OVER (
      PARTITION BY store_code,adb_time
    ) AS total_holiday_tables
  FROM uds.ads_trd_assess_time_split_report_mi
  WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
    and adb_time <= '20250709'
    AND ms >= '202506'          -- 月份筛选
  GROUP BY store_code, store_name, time_frame,adb_time,buss_table_num_total_mainland
)

,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
        ,week_day
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds= '${today}'
    --ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${biz_14}' 
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') <= '${today}'
)
,time_frame_data_with_lag AS (
    SELECT 
        a.store_code,
        a.store_name,
        a.adb_time,
        a.time_frame,
        a.buss_table_num_total_mainland,
        a.total_holiday_tables,
        week_day,
        LAG(a.buss_table_num_total_mainland) OVER (
            PARTITION BY a.store_code, a.time_frame, week_day 
            ORDER BY a.adb_time
        ) AS prev_buss_table_num
    FROM time_frame_data a
    LEFT JOIN peak_dates b 
        ON a.adb_time = b.use_date
    --WHERE a.store_name = '北京新四店'
)



,ranked_records AS (
    SELECT 
        store_code,
        store_name,
        adb_time,
        time_frame,
        buss_table_num_total_mainland,
        total_holiday_tables,
        week_day,
        prev_buss_table_num,
        ROW_NUMBER() OVER (
            PARTITION BY store_code, time_frame, week_day 
            ORDER BY adb_time DESC
        ) AS rn
    FROM time_frame_data_with_lag
)
,table1 as (
SELECT 
    store_code,
    store_name,
    adb_time,
    time_frame,
    buss_table_num_total_mainland,
    total_holiday_tables,
    week_day,
    prev_buss_table_num,
    -- 计算差值（当前值 - 前一个值）
    COALESCE(buss_table_num_total_mainland - prev_buss_table_num, 0) AS table_num_diff,
    -- 计算偏差率（差值绝对值 / 较大的buss_table_num_total_mainland值）
    CASE 
        WHEN GREATEST(buss_table_num_total_mainland, COALESCE(prev_buss_table_num, 0)) = 0 
        THEN 0 
        ELSE COALESCE(ABS(buss_table_num_total_mainland - prev_buss_table_num), 0) / 
             GREATEST(buss_table_num_total_mainland, COALESCE(prev_buss_table_num, 0)) 
    END AS deviation_rate
FROM ranked_records
WHERE rn = 1
)

,table2 as (
select store_code,store_name,total_holiday_tables,adb_time,    time_frame,
    buss_table_num_total_mainland, sum(abs(table_num_diff)) as table_diff from table1 
where prev_buss_table_num is not null
GROUP BY store_code,store_name,adb_time,total_holiday_tables,  time_frame,
    buss_table_num_total_mainland
)
,table3 as (
    select     store_code,
    store_name,
    adb_time,
    time_frame,
    buss_table_num_total_mainland,
    total_holiday_tables,
    week_day,
    prev_buss_table_num,
    deviation_rate
    from table1
)
SELECT 
    time_frame,
    week_day,
    -- 计算各区间占比
    ROUND(100.0 * SUM(CASE WHEN rate >= 0 AND rate < 0.1 THEN 1 ELSE 0 END) / total_count, 2) AS "0-0.1(%)",
    ROUND(100.0 * SUM(CASE WHEN rate >= 0.1 AND rate < 0.2 THEN 1 ELSE 0 END) / total_count, 2) AS "0.1-0.2(%)",
    ROUND(100.0 * SUM(CASE WHEN rate >= 0.2 AND rate < 0.3 THEN 1 ELSE 0 END) / total_count, 2) AS "0.2-0.3(%)",
    ROUND(100.0 * SUM(CASE WHEN rate >= 0.3 AND rate < 0.4 THEN 1 ELSE 0 END) / total_count, 2) AS "0.3-0.4(%)",
    ROUND(100.0 * SUM(CASE WHEN rate >= 0.4 AND rate < 0.5 THEN 1 ELSE 0 END) / total_count, 2) AS "0.4-0.5(%)",
    ROUND(100.0 * SUM(CASE WHEN rate >= 0.5 THEN 1 ELSE 0 END) / total_count, 2) AS ">0.5(%)",
    -- 保留原始计数作为参考
    total_count AS "时段总数据量"
FROM (
    SELECT 
        time_frame,
        deviation_rate AS rate,
        week_day,
        -- 计算每个时段的总行数
        COUNT(*) OVER (PARTITION BY time_frame,week_day) AS total_count
    FROM table1
) AS subquery

;
SELECT 
    time_frame,
    SUM(CASE WHEN rate >= 0 AND rate < 0.1 THEN 1 ELSE 0 END) AS "0-0.1",
    SUM(CASE WHEN rate >= 0.1 AND rate < 0.2 THEN 1 ELSE 0 END) AS "0.1-0.2",
    SUM(CASE WHEN rate >= 0.2 AND rate < 0.3 THEN 1 ELSE 0 END) AS "0.2-0.3",
    SUM(CASE WHEN rate >= 0.3 AND rate < 0.4 THEN 1 ELSE 0 END) AS "0.3-0.4",
    SUM(CASE WHEN rate >= 0.4 AND rate < 0.5 THEN 1 ELSE 0 END) AS "0.4-0.5",
    SUM(CASE WHEN rate >= 0.5 THEN 1 ELSE 0 END) AS ">0.5"
FROM (
    SELECT 
        time_frame,
        deviation_rate AS rate
    FROM table1
) AS subquery
GROUP BY time_frame;


select store_code,store_name,total_holiday_tables,adb_time,time_frame,buss_table_num_total_mainland,
buss_table_num_total_mainland / total_holiday_tables as rate
 from table2
where store_name = '北京新四店';

select time_frame,round(sum(table_diff) / sum(buss_table_num_total_mainland),4) as rate from table2
where total_holiday_tables is not null 
GROUP BY time_frame;




select store_code,time_frame,adb_time, round(sum(table_diff)/sum(total_holiday_tables),4) as rate from table2
GROUP BY store_code,time_frame,adb_time;
,rate_data as (
select store_code,store_name,(sum(table_diff) / sum(total_holiday_tables)) as table_diff_rate
from table2 
where adb_time <= '20250709'
and adb_time>='20250703'
and total_holiday_tables is NOT null
GROUP BY store_code,store_name
)
;
select adb_time , sum(table_diff) / sum(total_holiday_tables) from (
select    store_code,
    store_name,
    adb_time,
    time_frame,
    buss_table_num_total_mainland,
    total_holiday_tables,
    week_day,
    abs(table_num_diff) as table_diff,
    deviation_rate
     from table1
GROUP BY adb_time
;




with time_frame_data AS (
  SELECT
    store_code,
    store_name,
    adb_time,
    time_frame,
    -- 计算每个时段的总营业桌数
    nvl(buss_table_num_total_mainland,0) as timepart_table, 
    --SUM(buss_table_num_total_mainland) AS sum_timeframe_tables,
    -- 计算每个门店工作日类型的总营业桌数
    SUM(SUM(buss_table_num_total_mainland)) OVER (
      PARTITION BY store_code,adb_time
    ) AS total_tables
  FROM uds.ads_trd_assess_time_split_report_mi
  WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
    AND ms >= '202506'          -- 月份筛选
  GROUP BY store_code, store_name, time_frame,adb_time,buss_table_num_total_mainland
)
,result as (
select     store_code,
    store_name,
    adb_time,
    time_frame, 
    timepart_table,
    total_tables,
    ROUND(timepart_table / total_tables ,4) as rate
    from time_frame_data
where adb_time <= '20250702'
and adb_time>='20250626'
and timepart_table is not null
)


SELECT
    time_frame,
    COUNT(CASE WHEN rate BETWEEN 0 AND 0.05 THEN 1 END) AS "0-0.05",
    COUNT(CASE WHEN rate > 0.05 AND rate <= 0.1 THEN 1 END) AS "0.05-0.1",
    COUNT(CASE WHEN rate > 0.1 AND rate <= 0.15 THEN 1 END) AS "0.1-0.15",
    COUNT(CASE WHEN rate > 0.15 AND rate <= 0.2 THEN 1 END) AS "0.15-0.2",
    COUNT(CASE WHEN rate > 0.2 AND rate <= 0.25 THEN 1 END) AS "0.2-0.25",
    COUNT(CASE WHEN rate > 0.25 AND rate <= 0.3 THEN 1 END) AS "0.25-0.3",
    COUNT(CASE WHEN rate > 0.3 AND rate <= 0.35 THEN 1 END) AS "0.3-0.35",
    COUNT(CASE WHEN rate > 0.35 AND rate <= 0.4 THEN 1 END) AS "0.35-0.4",
    COUNT(CASE WHEN rate > 0.4 AND rate <= 0.45 THEN 1 END) AS "0.4-0.45",
    COUNT(CASE WHEN rate > 0.45 AND rate <= 0.5 THEN 1 END) AS "0.45-0.5",
    COUNT(CASE WHEN rate > 0.5 THEN 1 END) AS ">0.5"
FROM result t
where store_name <> '焦作三店'
GROUP BY time_frame
ORDER BY time_frame

;





with time_frame_data AS (
  SELECT
    store_code,
    store_name,
    adb_time,
    time_frame,
    -- 计算每个时段的总营业桌数
    nvl(buss_table_num_total_mainland,0) as timepart_table, 
    --SUM(buss_table_num_total_mainland) AS sum_timeframe_tables,
    -- 计算每个门店工作日类型的总营业桌数
    SUM(SUM(buss_table_num_total_mainland)) OVER (
      PARTITION BY store_code,adb_time
    ) AS total_tables
  FROM uds.ads_trd_assess_time_split_report_mi
  WHERE adb_time >= '${biz_14}'  -- 取过去14天数据
    AND ms >= '202506'          -- 月份筛选
  GROUP BY store_code, store_name, time_frame,adb_time,buss_table_num_total_mainland
)
,result as (
select     store_code,
    store_name,
    adb_time,
    time_frame, 
    timepart_table,
    total_tables,
    ROUND(timepart_table / total_tables ,4) as rate
    from time_frame_data
where adb_time <= '20250709'
and adb_time>='20250703'
and timepart_table is not null
)
,cut as (
       SELECT
        time_frame,
        COUNT(CASE WHEN rate BETWEEN 0 AND 0.1 THEN 1 END) AS count_0_01,
        COUNT(CASE WHEN rate > 0.1 AND rate <= 0.2 THEN 1 END) AS count_01_02,
        COUNT(CASE WHEN rate > 0.2 AND rate <= 0.3 THEN 1 END) AS count_02_03,
        COUNT(CASE WHEN rate > 0.3 AND rate <= 0.4 THEN 1 END) AS count_03_04,
        COUNT(CASE WHEN rate > 0.4 AND rate <= 0.5 THEN 1 END) AS count_04_05,
        COUNT(CASE WHEN rate > 0.5 THEN 1 END) AS count_above_05,
        COUNT(*) AS total_count  -- 计算每个时间分段的总记录数
    FROM result
    WHERE store_name <> '焦作三店'
    GROUP BY time_frame
)
 SELECT
    time_frame,
    ROUND(count_0_01 / total_count, 4) AS "0-0.1(%)",
    ROUND(count_01_02  / total_count, 4) AS "0.1-0.2(%)",
    ROUND(count_02_03  / total_count, 4) AS "0.2-0.3(%)",
    ROUND(count_03_04  / total_count, 4) AS "0.3-0.4(%)",
    ROUND(count_04_05  / total_count, 4) AS "0.4-0.5(%)",
    ROUND(count_above_05  / total_count, 4) AS ">0.5(%)",
    total_count  -- 可选：显示总记录数
FROM cut
ORDER BY time_frame;

SELECT
    time_frame,
    COUNT(CASE WHEN rate BETWEEN 0 AND 0.1 THEN 1 END) AS "0-0.1",
    COUNT(CASE WHEN rate > 0.1 AND rate <= 0.2 THEN 1 END) AS "0.1-0.2",
    COUNT(CASE WHEN rate > 0.2 AND rate <= 0.3 THEN 1 END) AS "0.2-0.3",
    COUNT(CASE WHEN rate > 0.3 AND rate <= 0.4 THEN 1 END) AS "0.3-0.4",
    COUNT(CASE WHEN rate > 0.4 AND rate <= 0.5 THEN 1 END) AS "0.4-0.5",
    COUNT(CASE WHEN rate > 0.5 THEN 1 END) AS ">0.5"
FROM result t
where store_name <> '焦作三店'
GROUP BY time_frame
ORDER BY time_frame

;






