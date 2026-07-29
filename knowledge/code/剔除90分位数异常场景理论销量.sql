--odps sql 
--********************************************************************--
--创建时间:2025-07-09 17:40:58
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 最近一个月门店实际售卖桌数   
with real_table as (
select store_code,sum(real_qty) as real_qty,adb_time,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
and model = 'final'
and adb_time<'${today}'
GROUP BY store_code,adb_time,ds
)
--营销日历过滤节假日数据
,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and festival_holiday is null
)
--实际售卖桌数关联营销日历--剔除节假日
,non_peak_data as (select store_code,real_qty,adb_time
from real_table
where EXISTS  (
    select 1
    from peak_dates
    where use_date = adb_time
)
)
,high_date as (
    select store_code,real_qty,adb_time,b.date_attribute from  non_peak_data a
left join peak_dates b
on a.adb_time = b.use_date
where b.date_attribute = 1
)
,low_date as (
    select store_code,real_qty,adb_time,b.date_attribute from  non_peak_data a
left join peak_dates b
on a.adb_time = b.use_date
where b.date_attribute = 2
)