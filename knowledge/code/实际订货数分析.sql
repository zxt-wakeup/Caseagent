---- 
SELECT
  data_id,
  adb_time,
  etl_time,
  store_name,
  store_code,
  shop_id,
  sap_store_id,
  customer_code,
  country_name,
  province_name,
  city_name,
  manager_region_name,
  store_type,
  store_status_name,
  material_code,
  material_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  storage_mode_label,
  material_base_unit_name,
  material_base_unit_code,
  is_abc,
  rel_status,
  dish_information,
  is_weekend,
  is_holiday,
  is_recommend,
  is_hx,
  forecast,
  version,
  recommendnum,
  real_order,
  inventory,
  sap_deal_inventory,
  inventory_count_change_amount,
  avg_hight_dailysales,
  avg_low_dailysales,
  sell_max_30,
  add_order_goods,
  reduce_sale_out,
  collect_out,
  order_date_recommend,
  order_date_real_order,
  simulation_inventory,
  avg_sale,
  order_data,
  order_date_recommend_byyy,
  recommend_byyy,
  order_data_goods,
  is_order_data_goods,
  wastage_material_flag,
  daily_material_flag,
  is_distribute_flag,
  is_status,
  simulation_inventory_yy,
  simulation_inventory_algo,
  simulation_inventory_theory,
  reference_sale,
  day_diff,
  simulation_turnover,
  algo_turnover,
  yy_turnover,
  sale_out,
  sale_out_nondaily,
  sample_statistical,
  material_group_id,
  surplus_available_stock,
  theory_stock,
  trans_inventory_all_real,
  trans_inventory_today,
  on_the_way_sales_num,
  algo_acceptance,
  yy_acceptance,
  sale_out_calc,
  sales_out_wastage_t1,
  ds
 FROM argo_2_dev.dwd_algo_seal_stock_all_index_df
 WHERE ds = '20260312' and parent_category_name in ('果蔬','保鲜');



 ---
 SELECT
-- 门店物料ID
store_code,
shop_id,
material_code,
material_group_id,

-- 时间
ds,
is_weekend,
is_holiday,
day_diff,

-- 物料属性
parent_category_id,
category_id,
storage_mode_label,
material_base_unit_code,
is_abc,
daily_material_flag,

-- 销售
avg_sale,
avg_hight_dailysales,
avg_low_dailysales,
sell_max_30,
sale_out,
sale_out_nondaily,
sale_out_calc,
reference_sale,
sales_out_wastage_t1,

-- 库存
inventory,
sap_deal_inventory,
simulation_inventory,
simulation_inventory_algo,
simulation_inventory_theory,
surplus_available_stock,
theory_stock,
trans_inventory_all_real,
trans_inventory_today,
on_the_way_sales_num,

-- 推荐订货
forecast,
recommendnum,
order_date_recommend,
recommend_byyy,

-- label
order_date_real_order

FROM argo_2.dwd_algo_seal_stock_all_index_df
WHERE ds >= '20260301' and parent_category_name in ('果蔬','保鲜');

---
SELECT
    ds,
    store_code,
    shop_id,
    material_code,
    material_group_id,

    is_weekend,
    is_holiday,

    parent_category_id,
    category_id,
    storage_mode_label,
    material_base_unit_code,
    is_abc,

    rel_status,
    forecast,
    recommendnum,
    order_date_recommend,
    order_date_recommend_byyy,
    day_diff,
    daily_material_flag,
    wastage_material_flag,
    is_distribute_flag,
    is_status,
    is_order_data_goods,

    surplus_available_stock,
    theory_stock,
    trans_inventory_all_real,
    trans_inventory_today,
    on_the_way_sales_num,
    reference_sale,

    order_date_real_order

FROM argo_2.dwd_algo_seal_stock_all_index_df
WHERE ds >= '20240101'
  AND is_recommend = 1
  AND rel_status = 1
  AND is_status = 1
  AND is_distribute_flag = 1
  AND is_order_data_goods = 1
;


----
CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_package_marketing_info_hzy_di(
    package_dish_name STRING COMMENT '套餐名称',
    package_dish_code STRING COMMENT '套餐编码',
    is_marketing STRING COMMENT '是否营销',
    heat_judge STRING COMMENT '热度预判(无低中高)',
    adjust_factor double COMMENT '后处理系数(默认1)',
    activity_remark STRING COMMENT '活动备注',
    activity_scope STRING COMMENT '活动范围',
    calc_log STRING COMMENT '加工日志'
)
PARTITIONED BY (ds STRING)
STORED AS aliorc
TBLPROPERTIES ('comment'='套餐营销活动标注信息');



----
SELECT
  package_dish_name,
  package_dish_code,
  is_marketing,
  heat_judge,
  adjust_factor,
  activity_remark,
  activity_scope,
  calc_log,
  ds
 FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
 WHERE ds = '20260319';
 

 --
 SELECT
  MIN(ds),max(ds)
 FROM alg_prd.dwd_forecast_dish_package_feature_df
 WHERE dayss = '20260322';


 -----
SELECT
  store_code,
  package_dish_code,
  dish_unicode,
  adb_time,
  forecast_qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di
 WHERE ds = '20260322' 
 AND source = 'lgbm2';

 ---
  SELECT
  *
 FROM alg_prd.dwd_pg_regularly_task_di
    where ds >= ${month_2};