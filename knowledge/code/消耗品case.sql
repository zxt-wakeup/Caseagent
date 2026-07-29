--odps sql 
--********************************************************************--
--创建时间:2026-04-07 19:32:19
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2_dev.dwd_small_start_inventory_df
 WHERE ds = '2026032711' and shop_name='深圳三十一店' and material_code='4233057';

 --
 set odps.sql.type.system.odps2 = true;

SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2.dwd_small_start_inventory_df
 WHERE ds = '20260327' and shop_name='深圳三十一店' and material_code='4233057';
 --
 SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2.dwd_small_start_inventory_df
 WHERE ds = '20260325' and shop_name='深圳五十七店' and material_code='3000013';

 --
  SELECT
 calc_inventory,IF(NVL(a.new_amount,0)  + NVL(a.so_far_amount,0) - NVL((a.so_far_real_qty*a.one_table_use),0) <0,0
         ,NVL(a.new_amount,0)  + NVL(a.so_far_amount,0) - NVL((a.so_far_real_qty*a.one_table_use),0))      
      AS calc_inventory1,a.new_amount,a.so_far_amount,a.so_far_real_qty,a.one_table_use
 FROM argo_2.dwd_small_start_inventory_df a
 WHERE ds = '20260325' and shop_name='深圳五十七店' and material_code='3000013';