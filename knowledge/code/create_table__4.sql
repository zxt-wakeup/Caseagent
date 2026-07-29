--odps sql 
--********************************************************************--
--创建时间:2023-07-05 14:16:50
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE udi_dev.src_mbr_aicall_dtl_di (
  chat_round BIGINT,
  call_instance_id STRING,
  finish_status_desc STRING,
  call_job_id STRING,
  customer_telephone STRING,
  call_job_name STRING,
  customer_name STRING,
  duration BIGINT,
  finish_status BIGINT,
  luyin_oss_url STRING,
  call_instance_status BIGINT,
  user_properties STRING,
  start_time STRING,
  end_time STRING,
  result_list STRING,
  call_properties STRING
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='ai外呼明细数据');
