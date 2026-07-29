--入： src_caiwu_haiwai_00
--出： de_ipms_dish_admin_mis_00

SELECT *
FROM alg_prd_DEV.src_haiwai_makt_hi_formal
WHERE ds = MAX_PT('alg_prd_DEV.src_haiwai_makt_hi_formal')

CREATE TABLE IF NOT EXISTS alg_prd.src_haiwai_makt_hi_formal(
	matnr STRING COMMENT '物料编号',
	spras STRING COMMENT '语言代码',
	mandt STRING COMMENT '集团',
	maktx STRING COMMENT '物料描述'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料描述');
CREATE TABLE IF NOT EXISTS alg_prd_dev.src_haiwai_makt_hi_formal(
	matnr STRING COMMENT '物料编号',
	spras STRING COMMENT '语言代码',
	mandt STRING COMMENT '集团',
	maktx STRING COMMENT '物料描述'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料描述');



CREATE TABLE IF NOT EXISTS alg_prd.src_haiwai_sap_mara_hi_formal(
	matnr STRING COMMENT '物料编号',
	mandt STRING COMMENT '集团',
	meins STRING COMMENT '基本计量单位'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARA常规数据');

CREATE TABLE IF NOT EXISTS alg_prd_dev.src_haiwai_sap_mara_hi_formal(
	matnr STRING COMMENT '物料编号',
	mandt STRING COMMENT '集团',
	meins STRING COMMENT '基本计量单位'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARA常规数据');


CREATE TABLE IF NOT EXISTS alg_prd_dev.src_haiwai_sap_marm_hi_formal(
	matnr STRING COMMENT '物料编号',
	meinh STRING COMMENT '物料下所有的单位',
	mandt STRING COMMENT '集团'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARM物料的单位');

CREATE TABLE IF NOT EXISTS alg_prd.src_haiwai_sap_marm_hi_formal(
	matnr STRING COMMENT '物料编号',
	meinh STRING COMMENT '物料下所有的单位',
	mandt STRING COMMENT '集团'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARM物料的单位');




CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_haiwai_makt_hi_formal
(
    matnr STRING COMMENT '物料编号',
    spras STRING COMMENT '语言代码',
    mandt STRING COMMENT '集团',
    maktx STRING COMMENT '物料描述'
) 
COMMENT '物料描述'
PARTITIONED BY
(
    ds    STRING
);

CREATE TABLE IF NOT EXISTS alg_prd.ods_haiwai_makt_hi_formal
(
    matnr STRING COMMENT '物料编号',
    spras STRING COMMENT '语言代码',
    mandt STRING COMMENT '集团',
    maktx STRING COMMENT '物料描述'
) 
COMMENT '物料描述'
PARTITIONED BY
(
    ds    STRING
);



CREATE TABLE IF NOT EXISTS alg_prd.ods_haiwai_sap_mara_hi_formal(
	matnr STRING COMMENT '物料编号',
	mandt STRING COMMENT '集团',
	meins STRING COMMENT '基本计量单位'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARA常规数据');

CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_haiwai_sap_mara_hi_formal(
	matnr STRING COMMENT '物料编号',
	mandt STRING COMMENT '集团',
	meins STRING COMMENT '基本计量单位'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARA常规数据');



CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_haiwai_sap_marm_hi_formal(
	matnr STRING COMMENT '物料编号',
	meinh STRING COMMENT '物料下所有的单位',
	mandt STRING COMMENT '集团'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARM物料的单位');


CREATE TABLE IF NOT EXISTS alg_prd.ods_haiwai_sap_marm_hi_formal(
	matnr STRING COMMENT '物料编号',
	meinh STRING COMMENT '物料下所有的单位',
	mandt STRING COMMENT '集团'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='MARM物料的单位');