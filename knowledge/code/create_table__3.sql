--odps sql 
--********************************************************************--
--创建时间:2023-07-03 10:55:36
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
DROP TABLE if EXISTS  alg_prd_dev.ads_mbr_belong_sample_df;
CREATE table if not EXISTS alg_prd_dev.ads_mbr_belong_sample_df(
    data_id STRING,
	belong_store_code STRING,
	mbr_id STRING,
	mbr_level_code STRING,
	adb_time STRING,
	data_time DATETIME,
	etl_time DATETIME
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='归属门店抽样');