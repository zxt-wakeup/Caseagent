--odps sql 
--********************************************************************--
--创建时间:2023-02-21 16:22:47
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_zdkh_capacity_df(
	store_code STRING COMMENT '门店编码',
	shopid STRING COMMENT 'pos的门店id',
	shopname STRING COMMENT '门店名称',
	capacity_sum STRING COMMENT '库容数量',
	adb_time STRING COMMENT '业务日期',
	etl_time STRING COMMENT '插入时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='门店库容表');


INSERT OVERWRITE TABLE alg_prd.ads_zdkh_capacity_df PARTITION (ds = '${bizdate}')
SELECT '101139','C1335267BC000000A60000000016E000','北京二十六店','100','${bizdate}',GETDATE()
UNION ALL
SELECT '105031','CA0552D16C0000009400000000140001','西安十九店','200','${bizdate}',GETDATE()
UNION ALL
SELECT '107515','E66F7658D00000008A0000000014B00C','北京四十五店','150','${bizdate}',GETDATE()
UNION ALL
SELECT '110776','404EC3403C7CD7B9000163E06628F015','西安三十四店','80','${bizdate}',GETDATE()
UNION ALL
SELECT '111735','41A7CD54A2605F64000163E06628F02D','西安三十八店','50','${bizdate}',GETDATE()
UNION ALL
SELECT '111745','41A7CD54A3605F64000163E06628F001','西安三十七店','20','${bizdate}',GETDATE()

SELECT *
FROM alg_prd.src_zdkh_capacity_df
WHERE ds = 20230220
;


ads_zdkh_capacity_df