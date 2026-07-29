--odps sql 
--********************************************************************--
--创建时间:2023-07-24 10:22:49
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（门店盘点排序功能配置表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ods_jxc_kpad_shop_config_df PARTITION (ds = '${bizdate}')
SELECT
  id,
  shop_id,
  config_type,
  config_name,
  config_key,
  config_value,
  company_id,
  ts,
  create_time,
  update_time
 FROM alg_prd.src_jxc_kpad_shop_config_df
 WHERE   ds = '${bizdate}'
;