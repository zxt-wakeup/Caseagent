--odps sql 
--********************************************************************--
--创建时间:2025-08-07 10:59:29
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd_dev.ods_chain_scm_inventory_count_details_df_test PARTITION (ds = '${todayhh}')
SELECT
  id,
  task_code,
  province_name,
  province_code,
  city_name,
  city_code,
  shop_code,
  shop_name,
  shop_id,
  depots_name,
  depots_code,
  material_code,
  material_name,
  material_unit_code,
  material_unit,
  goods_name,
  goods_code,
  sorting_inventory,
  surplus_available_stock,
  status,
  change_amount,
  inventory_date,
  inventory_user_code,
  inventory_user_name,
  dr,
  creator,
  modifier,
  create_time,
  update_time,
  mapping_goods_py_full,
  mapping_goods_py_short,
  general_ledger_code,
  general_ledger_name,
  etl_flag,
  etl_date,
  etl_time,
  seal_order_lock_inventory,
  available_stock,
  refund_lock_inventory,
  count_type
 FROM udi.ods_chain_scm_inventory_count_details_df
 WHERE ds = '${bizdate}' 


;