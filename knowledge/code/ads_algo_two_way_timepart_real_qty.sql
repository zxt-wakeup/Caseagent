--odps sql 
--********************************************************************--
--创建时间:2025-07-16 16:10:07
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as 
(
select 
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
from 
alg_prd.ads_algo_two_way_timepart_weekday_forecast
where ds = '${today-1}'
)
,table2 as (
select     store_code,
    store_name,
    time_frame,
    holiday_note,
    buss_table_num_total_mainland,
    adb_time
FROM uds.ads_trd_assess_time_split_report_mi t

  WHERE adb_time = '${today-1}'  -- 
    AND ms >= '202506'          -- 月份筛选
)
INSERT OVERWRITE TABLE alg_prd.ads_algo_two_way_timepart_real_qty PARTITION (ds = '${today-1}')
select 
    t1.store_code,
    t1.store_name,
    t1.time_frame,
    t1.holiday_note,
    t2.buss_table_num_total_mainland as real_qty,
    forecast_qty,
    fore_time_qty,
    t1.adb_time
    -- 统一日期字段：非周五用use_date，周五用adb_time
    from table1 t1 
    left join table2 t2
    on t1.store_code = t2.store_code
    and t1.time_frame = t2.time_frame
    and t1.adb_time = t2.adb_time
;



--   CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_two_way_timepart_real_qty(
--             store_code STRING COMMENT '门店编码',
--             store_name STRING COMMENT '门店名称',
--             time_frame STRING COMMENT '时段',
--             holiday_note string COMMENT '节假日类型',
--             real_qty DOUBLE COMMENT '当天分时段实际桌数',     
--             forecast_qty DOUBLE COMMENT '预测桌数',   
--             fore_time_qty DOUBLE COMMENT '分时段预测桌数', 
--             adb_time STRING  COMMENT '使用的历史数据的日期'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='相同属性日期-分时段桌数预测，两种方法结合');




select 
    adb_time
    ,time_frame
    ,SUM(a.fore_time_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.fore_time_qty>a.real_qty,a.fore_time_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.fore_time_qty<a.real_qty,a.real_qty-a.fore_time_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.fore_time_qty))/SUM(real_qty) AS ddr
from ads_algo_two_way_timepart_real_qty a


;
select * FROM uds.ads_trd_assess_time_split_report_mi t

  WHERE adb_time = '${today-1}'  -- 
    AND ms >= '202506'       ;


select * from alg_prd.dwd_forecast_table_model_di
where ds=20250713
and source='lgbm';