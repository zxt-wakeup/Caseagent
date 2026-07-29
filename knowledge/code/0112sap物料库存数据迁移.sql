CREATE TABLE IF NOT EXISTS udi.src_chain_makt_hf(
	mandt STRING COMMENT '集团',
	matnr STRING COMMENT '物料编号',
	spras STRING COMMENT '语言代码',
	maktx STRING COMMENT '物料描述',
	maktg STRING COMMENT '匹配码的大写物料描述',
	etl_flag STRING,
	etl_date STRING,
	etl_time DATETIME
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料描述');