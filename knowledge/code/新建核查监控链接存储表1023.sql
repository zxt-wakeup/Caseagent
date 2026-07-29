-- 1023号 果蔬保鲜提前下发 单独存储一个链接表
CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_feis_token_hi_early1h(
	folder_name STRING COMMENT '文件夹',
	 folder_token STRING COMMENT '文件夹token',
	 sheet_name STRING COMMENT '电子表格',
	 sheet_token STRING COMMENT '电子表格token',
	 etl_time DATETIME,
	 `type` STRING
) 
PARTITIONED BY (hi STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='飞书文档token记录表');