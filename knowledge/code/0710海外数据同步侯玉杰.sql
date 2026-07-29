--odps sql 
--********************************************************************--
--创建时间:2023-07-10 14:46:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_haiwai_makt_hi(
	matnr STRING COMMENT '物料编号',
	spras STRING COMMENT '语言代码',
	mandt STRING COMMENT '集团',
	maktx STRING COMMENT '物料描述'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料描述');

-------------------

CREATE TABLE IF NOT EXISTS alg_prd.src_haiwai_sap_mara_hi(
	matnr STRING COMMENT '物料编号',
	mandt STRING COMMENT '集团',
	MEINS STRING COMMENT '基本计量单位'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARA常规数据');

--------------------
CREATE TABLE IF NOT EXISTS alg_prd.src_haiwai_sap_marm_hi(
	matnr STRING COMMENT '物料编号',
	MEINH STRING COMMENT '物料下所有的单位',
	mandt STRING COMMENT '集团'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARM物料的单位');