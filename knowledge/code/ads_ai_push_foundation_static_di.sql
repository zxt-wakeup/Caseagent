--odps sql 
--********************************************************************--
--创建时间:2025-04-21 18:32:05
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ads_ai_push_foundation_static_di PARTITION(ds='${bizdate}')

with  ai_push_temporary as (
    SELECT
  adb_time,
  a.store_code,
  a.store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL     
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds,
  WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) as week_day,
  if(b.is_holiday=1 OR  b.next_day_is_holiday=1,1,0) as is_holiday
 FROM alg_prd.dwd_put_in_foundation_di a
 left JOIN (SELECT
                date_key,
                date_time,
                is_holiday,
                LEAD(is_holiday, 1) OVER (ORDER BY date_time) AS next_day_is_holiday
                FROM cmdm.dim_date_ya) b
on a.adb_time= replace(SUBSTR(b.date_time, 1, 10),'-','')
 WHERE ds >= '${bizdatemonth3}' and ds<='${bizdate}'
)


, table0 as(
    select store_code, store_name, capacity,cast(round(avg(cast(real_tabs_num as int)),0) as int) as real_tabs_num, cast(round(avg(cast(total_table as int)),0) as INT) as total_table
             from ai_push_temporary 
             GROUP BY store_code, store_name, capacity
)
,
table1 as (
    SELECT
    DISTINCT 
  forecast_date,
  a.store_code,
  time as hour,
 case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  cast(disperse_num as INT)  as forecast_walkin_num,
  open_time,
  cast(reserve_num as int) as reserve_num,
  ds,
  c.real_tabs_num,
  c.total_table,
  b.store_name,
    WEEKDAY(TO_DATE(forecast_date,"yyyymmdd")) as week_day,
  if(d.is_holiday=1 OR  d.next_day_is_holiday=1,1,0) as is_holiday
 FROM alg_prd.ods_forecast_put_in_foundation_di a
  left JOIN (SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,
  store_name) b
 ON  a.store_code = b.store_code
 left join ( select store_code as sc1, store_name as s1, capacity as c1,real_tabs_num, total_table from table0) c
  on a.store_code = c.sc1 and  
            case when a.capacity='8人桌' then 3
                when a.capacity='2~4人桌' then 1
                when a.capacity='6人桌' then 2
                when a.capacity='8人以上桌' then 4
                when a.capacity='包间' then 5
                ELSE NULL end = c.c1 -- 添加桌型信息
  left JOIN (SELECT
                date_key,
                date_time,
                is_holiday,
                LEAD(is_holiday, 1) OVER (ORDER BY date_time) AS next_day_is_holiday
                FROM cmdm.dim_date_ya) d
on a.forecast_date= replace(SUBSTR(d.date_time, 1, 10),'-','')
 WHERE a.ds = '${bizdate}'
)
,
his_disperse_saturate as (
    SELECT
                            store_name,
                            capacity,
                            week_day as dayofweek,
                            time as hour,
                            PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS disperse_saturate
                        FROM
                            ai_push_temporary
                        GROUP BY
                            store_name,
                            capacity,
                            week_day,
                            time
),
his_disperse_saturate1 as (SELECT
                                            store_name,
                                            capacity,
                                            is_holiday as day_type,
                                            time as hour,
                                            PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS dif_disperse_saturate
                                        FROM
                                            ai_push_temporary
                                        GROUP BY
                                            store_name,
                                            capacity,
                                            is_holiday,
                                            time),
  his_compliance_rate as (SELECT
                                    store_name,
                                    capacity,
                                    week_day as dayofweek,
                                    time as hour,
                                    GREATEST(nvl(SUM(pre_store_num)/sum(pre_num),1),0.6) as compliance_rate
                                FROM
                                    ai_push_temporary
                                GROUP BY
                                    store_name,
                                    capacity,
                                    time,
                                    week_day),
max_tab_num_st as (SELECT
                                store_name,
                                capacity,
                                time as hour,
                                PERCENTILE(CAST(max_tab_num AS bigint), 0.9) AS max_tab_num_90percent,
                                max(max_tab_num) as max_tab_num_max
                            FROM
                                ai_push_temporary
                            GROUP BY
                                store_name,
                                capacity,
                                time),
store_and_capacity as (
    SELECT
            store_code,
            capacity,
            total_table
        FROM
            ai_push_temporary
        GROUP BY
            store_code,
            capacity,
            total_table
),
his_push_week as (
    SELECT
            store_name,
            capacity,
            week_day as dayofweek,
            time as hour,
            nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num
        FROM
            ai_push_temporary
        GROUP BY
            store_name,
            capacity,
            time,
            week_day
),
his_push_day_type as (
    SELECT
            store_name,
            capacity,
            is_holiday as day_type,
            time as hour,
            nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num_type
        FROM
            ai_push_temporary
        GROUP BY
            store_name,
            capacity,
            time,
            is_holiday
)
SELECT 
        a.forecast_date,
        a.store_code,
        a.hour,
        a.capacity,
        a.forecast_walkin_num,
        a.open_time,
        a.reserve_num,
        a.real_tabs_num,
        a.total_table,
        a.store_name,
        a.week_day,
        a.is_holiday 
        ,b.disperse_saturate,
       c.dif_disperse_saturate,
       d.compliance_rate,
       e.max_tab_num_90percent,
       g.his_push_num 
    ,h.his_push_num_type
       from table1 a
left join his_disperse_saturate b on a.store_name = b.store_name and a.capacity = b.capacity and a.hour = b.hour and a.week_day = b.dayofweek
left join his_disperse_saturate1 c on a.store_name = c.store_name and a.capacity = c.capacity and a.hour = c.hour and a.is_holiday = c.day_type
left join his_compliance_rate d on a.store_name = d.store_name and a.capacity = d.capacity and a.hour = d.hour and a.week_day = d.dayofweek
left join max_tab_num_st e on a.store_name = e.store_name and a.capacity = e.capacity and a.hour = e.hour
left join store_and_capacity f on a.store_code = f.store_code and a.capacity = f.capacity
left join his_push_week g on a.store_name = g.store_name and a.capacity = g.capacity and a.hour = g.hour and a.week_day = g.dayofweek
LEFT JOIN his_push_day_type h on a.store_name = h.store_name and a.capacity = h.capacity and a.hour = h.hour and a.is_holiday = h.day_type
GROUP BY a.forecast_date,
        a.store_code,
        a.hour,
        a.capacity,
        a.forecast_walkin_num,
        a.open_time,
        a.reserve_num,
        a.real_tabs_num,
        a.total_table,
        a.store_name,
        a.week_day,
        a.is_holiday 
        ,b.disperse_saturate,
       c.dif_disperse_saturate,
       d.compliance_rate,
       e.max_tab_num_90percent,
       g.his_push_num 
    ,h.his_push_num_type;




---
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_ai_push_foundation_static_di(
-- 	forecast_date STRING,
-- 	 store_code STRING,
-- 	 `hour` STRING,
-- 	 capacity INT,
-- 	 forecast_walkin_num INT,
-- 	 open_time STRING,
-- 	 reserve_num INT,
-- 	 real_tabs_num STRING,
-- 	 total_table STRING,
-- 	 store_name STRING,
-- 	 week_day BIGINT,
-- 	 is_holiday INT,
-- 	 disperse_saturate DOUBLE,
-- 	 dif_disperse_saturate DOUBLE,
-- 	 compliance_rate DOUBLE,
-- 	 max_tab_num_90percent DOUBLE,
-- 	 his_push_num DOUBLE,
-- 	 his_push_num_type DOUBLE) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='投放基础统计数据') 
-- LIFECYCLE 300;
---
-- selecT store_code,forecast_date,`hour`,capacity, COUNT(1) FROM alg_prd.ads_ai_push_foundation_static_di 
-- WHERE ds = '${bizdate}' GROUP BY store_code,forecast_date,`hour`,capacity HAVING COUNT(1) > 1;

-- ---
-- selecT *FROM alg_prd.ads_ai_push_foundation_static_di 
-- WHERE ds = '${bizdate}' and store_code= '100800' 
-- and forecast_date='20250421' and hour=0 and capacity=1;


-- ---
-- select * from alg_prd.ads_ai_push_foundation_static_di where ds=20250423 and store_name='深圳六十二店';