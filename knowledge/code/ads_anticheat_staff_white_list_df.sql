--@exclude_input=alg_prd.dwd_anticheat_staff_white_list_df
--odps sql 
--********************************************************************--
--创建时间:2023-08-21 14:29:16
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_anticheat_staff_white_list_df PARTITION (ds = ${bizdate})
SELECT
uuid() AS data_id
,create_time
,store_type 
,store_name 
,moblie
,mbr_id 
,mbr_level
,getdate() AS etl_time
,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
FROM alg_prd.dwd_anticheat_staff_white_list_df a
WHERE ds = ${bizdate} AND type="2";


--CREATE TABLE IF NOT EXISTS alg_prd.ads_anticheat_staff_white_list_df(
--    data_id STRING,
--	create_time STRING COMMENT '入库日期',
--	store_type STRING COMMENT '类型',
--	store_name STRING COMMENT '填写门店',
--	moblie STRING COMMENT '会员账号',
--	mbr_id STRING COMMENT '会员id',
--	mbr_level STRING COMMENT '会员等级',
--    etl_time STRING,
--    adb_time STRING
--) comment  '疑似员工积分白名单'
--PARTITIONED BY (ds STRING) 