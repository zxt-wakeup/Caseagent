
drop table alg_prd_dev.dwd_forecast_table_basedata_lgbm_di_0726;
CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_table_basedata_lgbm_di_0726(
	store_code STRING COMMENT '门店ID',
	 city STRING COMMENT '城市编码',
	 city_level STRING COMMENT '城市等级',
	 province STRING COMMENT '省份编码',
	 mj STRING COMMENT '是否美甲',
	 `type` STRING COMMENT '菜品小类',
	 wk STRING COMMENT '周几',
	 adb_time STRING COMMENT '业务日期',
	 weather_code STRING COMMENT '天气编码',
	 air_temperature STRING COMMENT '温度',
	 num_residence STRING COMMENT '住宅',
	 num_school STRING COMMENT '学校数量',
	 num_shopping STRING COMMENT '购物',
	 num_catering STRING COMMENT '餐饮',
	 num_sights STRING COMMENT '风景名胜',
	 qty STRING COMMENT '销量',
	 cycle_ratio STRING COMMENT '全城桌数同比*',
	 rise_ratio STRING COMMENT '全城门店上升比例*',
	 decline_ratio STRING COMMENT '全城门店下降比例*',
	 sample_weight STRING COMMENT '样本权重字段*',
	 x_school STRING COMMENT '寒暑假特征',  ---新增
	 week_of_year STRING COMMENT '时序特征',---新增
	 lag1 STRING COMMENT '延1',
	 lag2 STRING COMMENT '延2',
	 lag3 STRING COMMENT '延3',
	 lag4 STRING COMMENT '延4',
	 lag5 STRING COMMENT '延5',
	 lag6 STRING COMMENT '延6',
	 lag7 STRING COMMENT '延7',
	 lag8 STRING COMMENT '延8',
	 lag9 STRING COMMENT '延9',
	 lag10 STRING COMMENT '延10',
	 lag11 STRING COMMENT '延11',
	 lag12 STRING COMMENT '延12',
	 lag13 STRING COMMENT '延13',
	 lag14 STRING COMMENT '延14',
	 sum2 STRING COMMENT '求和2*',
	 sum3 STRING COMMENT '求和3',
	 sum7 STRING COMMENT '求和7',
	 sum9 STRING COMMENT '求和8,9*',
	 sum10 STRING COMMENT '求和8,9,10',
	 sum14 STRING COMMENT '求和8-14',
	 trend1 STRING COMMENT 'lag1/lag8',
	 trend2 STRING COMMENT 'sum2/sum9*',
	 trend3 STRING COMMENT 'sum3/sum10',
	 trend7 STRING COMMENT 'sum7/sum14',
	 period STRING COMMENT 'lag7/sum7'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='桌数预测特征预处理表_特征添加');

 
