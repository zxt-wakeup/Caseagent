--odps sql 
--********************************************************************--
--创建时间:2026-05-19 16:30:44
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT
  pos_store_id,
  store_code,
  busi_date,
  forecast_date,
  date_type,
  dish_unicode,
  hh,
  hour_sale_cnt,
  day_sale_cnt,
  hour_sale_ratio,
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name,
  hour_forecast_qty_raw,
  history_hour_sale_cnt,
  history_day_sale_cnt,
  ratio_source,
  category_name,
  ds
 FROM argo_2.dwd_dish_hour_forecast_df
 WHERE ds = '20260518' and pos_store_id='461F111F5CF7EC3C000163E06011D090';

 --
 select * from 
 cmdm.dim_pub_store_basic
where 
ds = MAX_PT('cmdm.dim_pub_store_basic')
and store_name = '北京八十三店';