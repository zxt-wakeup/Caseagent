--odps sql 
--********************************************************************--
--创建时间:2026-05-28 11:04:24
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
SELECT
  store_code,
  store_name,
  forecast_date,
  data_type,
  hh,
  dish_unicode,
  dish_name,
  standard_name,
  category_name,
  group_role_code,
  group_role_name,
  window_can_prepare,
  hour_sale_cnt,
  prepare_standard_seconds,
  sum_time
 FROM argo_2.ads_argo_prepare_dish_hour_df
 WHERE ds = MAX_PT('argo_2.ads_argo_prepare_dish_hour_df') 
)


INSERT OVERWRITE TABLE argo_2.ads_argo_prepare_dish_day_df PARTITION(ds='${today}')
select   
        store_code,
        store_name,
        forecast_date,
        data_type,
        dish_unicode,
        dish_name,
        standard_name,
        category_name,
        group_role_code,
        group_role_name,
        window_can_prepare,
        sum(hour_sale_cnt) as day_cnt,
        prepare_standard_seconds,
        sum(sum_time) as day_times
    from table1
    group by 
        store_code,
        store_name,
        forecast_date,
        data_type,
        dish_unicode,
        dish_name,
        standard_name,
        category_name,
        group_role_code,
        group_role_name,
        window_can_prepare,
        prepare_standard_seconds
        ;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_prepare_dish_day_df(
-- 	store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 forecast_date STRING COMMENT '预测日期',
-- 	 data_type STRING COMMENT '日期类型',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 standard_name STRING COMMENT '菜品规格',
-- 	 category_name STRING COMMENT '菜品分类',
-- 	 group_role_code STRING COMMENT '菜品绑定小组岗位编码',
-- 	 group_role_name STRING COMMENT '菜品绑定小组岗位名称',
-- 	 window_can_prepare STRING COMMENT '上菜房是否可备',
-- 	 day_cnt DOUBLE COMMENT '菜品全天预测销量',
-- 	 prepare_standard_seconds DECIMAL(38,18) COMMENT '菜品备菜标准工时（秒）',
-- 	 day_times DECIMAL(38,18) COMMENT '菜品全体原始预测备菜工时（秒）,菜品预测备菜量×菜品备菜标准工时（秒)'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='上菜房各岗位单日原始预测表');