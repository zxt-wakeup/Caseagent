--odps sql 
--********************************************************************--
--创建时间:2022-12-08 17:44:16
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_ticket_detail_hh_df PARTITION (ds='${today}')
SELECT
  data_id,
  ticket_id,
  complaint_channel,
  to_date(create_time,'yyyy-mm-dd hh:mi:ss') AS create_time,
  task_end_time,
  store_id,
  store_name,
  manager_name,
  manager_fmy_name,
  manager_region_name,
  table_num,
  store_status_name,
  ticket_content,
  handle_result,
  paid_flag,
  paid_amount,
  reject_flag,
  reject_reason,
  is_count,
  type4_id,
  type4_name,
  type3_id,
  type3_name,
  type2_id,
  type2_name,
  type1_id,
  type1_name,
  call_back_flag,
  complaint_frequency,
  malice_complaint_frequency,
  member_phone,
  member_level,
  member_name,
  customer_service,
  task_end_duration,
  getdate() as etl_time,
  ticket_type
 FROM alg_prd.dwd_anticheat_ticket_detail_hh_df
 WHERE ds = '${today}' 