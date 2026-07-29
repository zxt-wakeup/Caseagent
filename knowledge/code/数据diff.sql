--odps sql 
--********************************************************************--
--创建时间:2026-01-16 14:30:33
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
---- 
SELECT
  data_id,
  shop_id,
  shop_name,
  material_code,
  material_unit_name,
  material_unit_code,
  material_replace_code,
  busi_date,
  change_type,
  change_amount,
  new_amount,
  ds
 FROM argo_2_dev.dws_chain_scm_material_change_record_df
 WHERE ds = '20260114' and shop_id='41556795AFE10E8F000163E06628F001' and busi_date='20251115'
  ORDER BY material_code,busi_date;
 
 ----
set odps.sql.type.system.odps2 = true;
---- 
SELECT
  data_id,
  shop_id,
  shop_name,
  material_code,
  material_unit_name,
  material_unit_code,
  material_replace_code,
  busi_date,
  change_type,
  change_amount,
  new_amount,
  ds
 FROM argo_2.dws_chain_scm_material_change_record_df
 WHERE ds = '20260114' and shop_id = '41556795AFE10E8F000163E06628F001' and busi_date='20251115'
 ORDER BY material_code,busi_date;

 ---
 set odps.sql.type.system.odps2 = true;
---- 
SELECT
  data_id,
  shop_id,
  shop_name,
  material_code,
  material_unit_name,
  material_unit_code,
  material_replace_code,
  busi_date,
  change_type,
  change_amount,
  new_amount,
  ds
 FROM argo_2_dev.dws_chain_scm_material_change_record_df
 WHERE ds = '20260114' and shop_name like "%焰请%" and shop_name='焰请南昌一店' and busi_date='20251208'
  and material_code='1000002'
  ORDER BY material_code,busi_date;
 
 ----
set odps.sql.type.system.odps2 = true;
---- 
SELECT
  data_id,
  shop_id,
  shop_name,
  material_code,
  material_unit_name,
  material_unit_code,
  material_replace_code,
  busi_date,
  change_type,
  change_amount,
  new_amount,
  ds
 FROM argo_2.dws_chain_scm_material_change_record_df
 WHERE ds = '20260114'  and shop_name like "%焰请%" and shop_name='焰请南昌一店' and busi_date='20251208'
 and material_code='1000002'
 ORDER BY material_code,busi_date;

 ---
 SELECT *         FROM  cmdm.dim_pub_store_basic AS b 
        WHERE  b.ds = MAX_PT('cmdm.dim_pub_store_basic');

---
SELECT
  parent_category_name,count(1)
 FROM argo_2_dev.dwd_jxc_order_sale_stock_all_index_df
 WHERE ds = '20260115' GROUP BY parent_category_name;


---- 
 SELECT
  store_code,material_code,COUNT(1)
 FROM argo_2_dev.dwd_jxc_order_sale_stock_all_index_df
 WHERE ds = '20260115' GROUP BY 
 store_code,material_code HAVING COUNT(1)>1;