--odps sql 
--********************************************************************--
--创建时间:2025-02-10 13:58:51
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

---
set odps.sql.type.system.odps2 = true;
insert OVERWRITE table  alg_prd.dws_stock_goods_inventory_snapshot_hh_df PARTITION (ds = ${todayhh})
 with table1 as (
 SELECT
  id,
  shop_id,
  shop_name,
  shop_code,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  change_amount,
  old_amount,
  new_amount,
  change_type,
  change_type_name,
  change_time,
  extend_item_id,
  platform,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  dish_info,
  dish_num,
  surplus_available_stock,
  refund_lock_inventory,
  seal_order_lock_inventory,
  dish_id,
  dish_bom_detail_id,
  ds,
   ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = ${bizdate} and   -- 等于业务日期，其实是最新数据
    create_time< TO_DATE(${todayhh}, 'yyyymmddhh')  -- 必须小于小时快照
    ORDER BY id DESC ),
table2 as (
        SELECT shop_code,shop_id,material_code,  surplus_available_stock,refund_lock_inventory, seal_order_lock_inventory,change_time,material_unit_code,material_name,material_unit
        from table1 where rn=1
    ),
table3 as (
    select * from alg_prd.src_seal_stock_scm_inventory_day_df WHERE ds=${today}
),
table4 as (
    select shop_code,material_code,surplus_available_stock,round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,'change_recode' as source,change_time,material_unit_code,shop_id,material_name,material_unit from table2
    union 
    select shop_code,material_code,surplus_available_stock,available_stock,'inventory' as source,update_time as change_time,material_unit_code,shop_id,  material_name,material_unit from table3 a WHERE 
          not EXISTS (SELECT 1 from table2 b where a.shop_id=b.shop_id and a.material_code=b.material_code)
)
select * from table4
;
--

-- ALTER TABLE alg_prd.dws_stock_goods_inventory_snapshot_hh_df
-- ADD COLUMNS (material_unit_code STRING);
-- ALTER TABLE alg_prd_dev.dws_stock_goods_inventory_snapshot_hh_df
-- ADD COLUMNS (material_unit_code STRING);
-- ALTER TABLE alg_prd.dws_stock_goods_inventory_snapshot_hh_df
-- ADD COLUMNS (shop_id STRING);
-- ALTER TABLE alg_prd_dev.dws_stock_goods_inventory_snapshot_hh_df
-- ADD COLUMNS (shop_id STRING);
-- SELECT * from hzy_virtual_inventory_0205;
--
-- ALTER TABLE alg_prd_dev.dws_stock_goods_inventory_snapshot_hh_df
-- ADD COLUMNS (
--     material_name STRING COMMENT '物料名称',
--     material_unit STRING COMMENT '物料单位名称'
-- );
--
-- CREATE TABLE IF NOT EXISTS alg_prd.dws_stock_goods_inventory_snapshot_hh_df(
--         shop_code STRING,
--          material_code STRING,
--          surplus_available_stock DOUBLE,
--          available_stock DOUBLE,
--          source STRING,
--          change_time DATETIME
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='库存快照表') 
-- LIFECYCLE 60;
--
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.src_seal_stock_scm_inventory_day_df(
-- 	id BIGINT COMMENT '主键',
-- 	 shop_code STRING COMMENT '门店编码',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 shop_id STRING COMMENT 'POS门店ID',
-- 	 province_name STRING COMMENT '省',
-- 	 province_code STRING COMMENT '省code',
-- 	 city_name STRING COMMENT '市',
-- 	 city_code STRING COMMENT '市code',
-- 	 depots_name STRING COMMENT '分库名称',
-- 	 depots_code STRING COMMENT '分库code',
-- 	 material_code STRING COMMENT '物料名称code',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 material_unit_code STRING COMMENT '物料单位code',
-- 	 material_unit STRING COMMENT '物料单位',
-- 	 goods_name STRING COMMENT '货物类型',
-- 	 goods_code STRING COMMENT '货物类型code',
-- 	 open_time DATETIME COMMENT '最新的开货时间',
-- 	 total_inventory DOUBLE COMMENT '总库存',
-- 	 surplus_available_stock DOUBLE COMMENT '剩余库存',
-- 	 available_stock DOUBLE COMMENT '剩余可用库存',
-- 	 loss_inventory DOUBLE COMMENT '报损库存',
-- 	 differences_inventory DOUBLE COMMENT '差异库存',
-- 	 refund_lock_inventory DOUBLE COMMENT '退货预占库存',
-- 	 seal_order_lock_inventory DOUBLE COMMENT '销售订单预占库存',
-- 	 refund_inventory DOUBLE COMMENT '退货库存',
-- 	 `status` STRING COMMENT '数据状态，生效0；未生效1',
-- 	 dr STRING COMMENT 'Y删除；N未删除',
-- 	 creator STRING COMMENT '创建人',
-- 	 modifier STRING COMMENT '修改人',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 update_time DATETIME COMMENT '修改时间',
-- 	 mapping_goods_py_full STRING COMMENT '映射物料名称全拼',
-- 	 mapping_goods_py_short STRING COMMENT '映射物料名称简拼',
-- 	 `version` BIGINT COMMENT '版本号（乐观锁）'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='库存查询表-数据处理(每小时跑版本)') 
-- LIFECYCLE 30;