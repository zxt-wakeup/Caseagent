--odps sql 
--********************************************************************--
--创建时间:2023-04-13 14:42:07
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT
  parent_category_id,
  shop_id,
  shop_name,
  material_name,
  material_code,
  sale_quantity,
  qty_sum,
  qty_total,
  qty_tag,
  is_abc,
  material_unit,
  material_unit_code,
  etl_date,
  ws
 FROM alg_prd.dwd_algo_material_grading_wi
 WHERE ws = '20230409' 
 AND shop_name = '西安二十六店'
 AND parent_category_id = 'C25A97FCD00000008E0000000035700A'