--odps sql 
--********************************************************************--
--创建时间:2025-08-07 10:52:51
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

--  CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_chain_scm_inventory_count_details_df_test(
-- 	id BIGINT COMMENT '主键',
-- 	 task_code STRING COMMENT '盘点任务code',
-- 	 province_name STRING COMMENT '省份',
-- 	 province_code STRING COMMENT '省份code',
-- 	 city_name STRING COMMENT '城市名字',
-- 	 city_code STRING COMMENT '城市code',
-- 	 shop_code STRING COMMENT '门店编码',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 shop_id STRING COMMENT 'POS门店ID',
-- 	 depots_name STRING COMMENT '分库名称',
-- 	 depots_code STRING COMMENT '分库code',
-- 	 material_code STRING COMMENT '物料名称code',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 material_unit_code STRING COMMENT '物料单位code',
-- 	 material_unit STRING COMMENT '物料单位',
-- 	 goods_name STRING COMMENT '货物类型',
-- 	 goods_code STRING COMMENT '货物类型code',
-- 	 sorting_inventory DOUBLE COMMENT '盘点库存',
-- 	 surplus_available_stock DOUBLE COMMENT '剩余库存',
-- 	 `status` STRING COMMENT '数据状态，生效0；未生效1',
-- 	 change_amount STRING COMMENT '盘盈盘亏；变化量',
-- 	 inventory_date STRING COMMENT '盘点时间',
-- 	 inventory_user_code STRING COMMENT '盘点人code',
-- 	 inventory_user_name STRING COMMENT '盘点人名字',
-- 	 dr STRING COMMENT 'Y删除；N存在',
-- 	 creator STRING COMMENT '创建人',
-- 	 modifier STRING COMMENT '修改人',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 update_time DATETIME COMMENT '修改时间',
-- 	 mapping_goods_py_full STRING COMMENT '映射物料全拼',
-- 	 mapping_goods_py_short STRING COMMENT '映射物料简拼',
-- 	 general_ledger_code STRING COMMENT '总账科目code',
-- 	 general_ledger_name STRING COMMENT '总账科目名称',
-- 	 etl_flag STRING COMMENT '增删标识',
-- 	 etl_date STRING COMMENT '业务数据变动时间',
-- 	 etl_time DATETIME COMMENT '增量数据批量写入时间',
-- 	 seal_order_lock_inventory DOUBLE COMMENT '盘点前的预占库存',
-- 	 available_stock DOUBLE COMMENT '盘点前剩余可用库存',
-- 	 refund_lock_inventory DOUBLE COMMENT '盘点前的退货预占库存',
-- 	 count_type STRING COMMENT '盘点类型 1 库存盘点 2 pos物料盘点'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='库存盘点明细');