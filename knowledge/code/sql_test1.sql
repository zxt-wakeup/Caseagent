--odps sql 
--********************************************************************--
--创建时间:2026-06-08 13:47:31
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_position_shift_dish_detail_df(
    store_code STRING COMMENT '门店编码',
    store_name STRING COMMENT '门店名称',
    forecast_date STRING COMMENT '预测日期',
    data_type STRING COMMENT '日期类型',
    source_position_code STRING COMMENT '原无人岗位编码',
    source_position_name STRING COMMENT '原无人岗位名称',
    source_priority BIGINT COMMENT '原无人岗位优先级',
    target_position_code STRING COMMENT '目标有人岗位编码',
    target_position_name STRING COMMENT '目标有人岗位名称',
    target_priority BIGINT COMMENT '目标有人岗位优先级',
    dish_unicode STRING COMMENT '菜品短编码',
    dish_name STRING COMMENT '菜品名称',
    window_can_prepare STRING COMMENT '上菜房是否可备',
    total_hour_sale_cnt DOUBLE COMMENT '单日预测备菜量',
    total_prepare_seconds BIGINT COMMENT '单日预测备菜工时秒',
    target_gap_seconds_before BIGINT COMMENT '目标岗位原始缺口秒',
    is_fallback STRING COMMENT '是否分配至最低优先级兜底岗位',
    assign_reason STRING COMMENT '分配原因'
)
PARTITIONED BY (ds STRING COMMENT '分区日期')
STORED AS aliorc
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='未锁定岗位菜品平移补位明细表'
);



CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_position_shift_dish_hour_df(
    store_code STRING COMMENT '门店编码',
    store_name STRING COMMENT '门店名称',
    forecast_date STRING COMMENT '预测日期',
    data_type STRING COMMENT '日期类型',
    hh INT COMMENT '小时',
    dish_unicode STRING COMMENT '菜品短编码',
    dish_name STRING COMMENT '菜品名称',
    standard_name STRING COMMENT '菜品规格',
    category_name STRING COMMENT '菜品分类',
    source_group_role_code STRING COMMENT '原岗位编码',
    source_group_role_name STRING COMMENT '原岗位名称',
    target_group_role_code STRING COMMENT '建议岗位编码',
    target_group_role_name STRING COMMENT '建议岗位名称',
    window_can_prepare STRING COMMENT '上菜房是否可备',
    hour_sale_cnt DOUBLE COMMENT '小时预测销量',
    prepare_standard_seconds DECIMAL(38,18) COMMENT '备菜标准工时秒',
    sum_time DECIMAL(38,18) COMMENT '小时预测备菜工时秒',
    transfer_type STRING COMMENT 'ORIGINAL原岗位保留/TRANSFER平移'
)
PARTITIONED BY (ds STRING COMMENT '分区日期')
STORED AS aliorc
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='锁定岗位小时建议备菜预测表'
);





SELECT
  store_code,
  store_name,
  forecast_date,
  data_type,
  source_position_code,
  source_position_name,
  source_priority,
  target_position_code,
  target_position_name,
  target_priority,
  dish_unicode,
  dish_name,
  window_can_prepare,
  total_hour_sale_cnt,
  total_prepare_seconds,
  target_gap_seconds_before,
  is_fallback,
  assign_reason,
  ds
 FROM argo_2_dev.ads_argo_position_shift_dish_detail_df
 WHERE ds = '20260608' 
 ;



select store_name,target_group_role_name,sum(sum_time) as sum_time from (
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
  source_group_role_code,
  source_group_role_name,
  target_group_role_code,
  target_group_role_name,
  window_can_prepare,
  hour_sale_cnt,
  prepare_standard_seconds,
  sum_time,
  transfer_type,
  ds
 FROM argo_2_dev.ads_argo_position_shift_dish_hour_df
 WHERE ds = '20260608' 
)
GROUP BY store_name,target_group_role_name
;



SELECT
  store_code,
  store_name,
  forecast_date,
  data_type,
  all_people_num,
  priority,
  position_code,
  position_name,
  position_people_num,
  standard_shift_minutes,
  position_total_standard_minutes,
  position_total_standard_seconds,
  prepare_predict_seconds,
  pass_dish_predict_seconds,
  position_original_predict_seconds,
  position_original_gap_seconds,
  ds
 FROM argo_2_dev.ads_argo_position_gap_time_df
 WHERE ds = '20260608' 

 ;






 SELECT
  customer_code,
  pos_store_id,
  store_code,
  store_name,
  prov_name,
  city_name,
  area,
  mid_store_flag,
  parent_category_name,
  storage_mode_label,
  wastage_material_flag,
  material_cnt,
  sales_amount,
  sales_money,
  begin_available_stock,
  begin_available_stock_money,
  receive_amount,
  receive_money,
  return_amount,
  return_money,
  expire_amount,
  expire_money,
  borrow_amount,
  borrow_money,
  sellout_numerator,
  sellout_denominator,
  sellout_rate,
  turnover,
  actual_delivery_qty,
  plan_delivery_qty,
  cover_numerator,
  cover_denominator,
  cover_rate,
  algo_acceptance_numerator,
  algo_acceptance_denominator,
  algo_acceptance_rate,
  automation_numerator,
  automation_denominator,
  automation_rate,
  forecast_t1,
  t1_forecast_bias,
  forecast_t2,
  t2_forecast_bias,
  order_date_recommend_base_unit,
  order_date_recommend_unit,
  order_date_real_order_base_unit,
  order_date_real_order_unit,
  biz_date
 FROM argo_2.dwd_jxc_store_material_agg_data_base_df
 WHERE ds = '20260607' 
 and store_name = '北京一百零八店';