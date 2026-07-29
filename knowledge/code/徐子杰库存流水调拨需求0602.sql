--odps sql 
--********************************************************************--
--创建时间:2026-06-02 13:46:21
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

create table uat.xzj_0602 AS 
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
  busi_date,
  bill_no,
  ds
 FROM udi.ods_chain_scm_material_change_record_df AS a
 WHERE ds = '20260601' 
        AND a.change_time >= TO_DATE(20260330, 'yyyymmdd')
        AND a.change_time < TO_DATE(20260601, 'yyyymmdd')
        AND (shop_name LIKE '%北京%' OR shop_name LIKE '%深圳%')
        AND change_type IN ('REDUCE_ALLOCATE','ADD_ALLOCATE')