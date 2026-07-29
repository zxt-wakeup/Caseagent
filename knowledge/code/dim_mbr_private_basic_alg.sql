--odps sql 
--********************************************************************--
--创建时间:2025-09-04 18:34:40
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dim_mbr_private_basic_alg PARTITION(ds)
SELECT mbr_id,unionid,ds
FROM  cmdm.dim_mbr_private_basic
WHERE ds=MAX_PT('cmdm.dim_mbr_private_basic') GROUP BY mbr_id,unionid,ds;


----
-- CREATE TABLE IF NOT EXISTS alg_prd.dim_mbr_private_basic_alg(
-- 	mbr_id STRING COMMENT '海底捞侧会员ID',
-- 	 unionid STRING COMMENT '微信用户的唯一标识'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='企微用户数据(20240524-20240527日分区数据暂不可用)');