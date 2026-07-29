--odps sql 
--********************************************************************--
--创建时间:2023-07-04 16:59:07
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- drop table IF EXISTS alg_prd.dwd_forecast_material_classify_features_di_v1;
CREATE TABLE alg_prd.dwd_forecast_material_classify_features_di_v1(
	store_code STRING COMMENT '门店ID',
	daytime STRING COMMENT '预报时间',
	day_weather STRING COMMENT '白天天气情况',
	day_weather_code STRING COMMENT '白天天气编码',
	night_weather STRING COMMENT '晚上天气情况',
	night_weather_code STRING COMMENT '晚上天气编码',
	day_air_temperature STRING COMMENT '白天天气气温',
	night_air_temperature STRING COMMENT '晚上天气气温',
	area_city_id STRING COMMENT '城市',
	area_level STRING COMMENT '城市等级',
	format_open_date STRING COMMENT '开业日期',
	city_name STRING COMMENT '城市名',
	province_name STRING COMMENT '省',
	is_last_day_of_month STRING COMMENT '是否月末',
	is_weekend STRING COMMENT '是否周末',
	is_holiday STRING COMMENT '是否节假日',
	is_solar_term STRING COMMENT '是否节气',
	is_working_day STRING COMMENT '是否工作日',
	holiday_type STRING COMMENT '节假日类型',
	other_holiday_type STRING COMMENT '其他节假日类型',
	shop_id STRING COMMENT '门店id',
	material_code STRING COMMENT '原料code',
	material_name STRING COMMENT '原料名',
	parent_category_name STRING COMMENT '父类名',
	parent_category_id STRING COMMENT '父类id',
	category_name STRING COMMENT '类名',
	busi_date STRING COMMENT '计算日',
    qty STRING COMMENT '销量',
	material_base_unit_name STRING COMMENT '基本单位名',
	material_base_unit_code STRING COMMENT '基本单位code',
	day_type STRING COMMENT '日期类型',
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
	sum2 STRING COMMENT '求和2',
	sum3 STRING COMMENT '求和3',
	sum7 STRING COMMENT '求和7',
	sum9 STRING COMMENT '求和8,9',
	sum10 STRING COMMENT '求和8,9,10',
	sum14 STRING COMMENT '求和8-14',
	trend1 STRING COMMENT 'lag1/lag8',
	trend2 STRING COMMENT 'lag2/lag8',
	trend3 STRING COMMENT 'sum3/sum10',
	trend7 STRING COMMENT 'sum7/sum14',
	period STRING COMMENT 'lag7/sum7'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='原料销量预测特征预处理表');




-- 更新dwd
ALTER TABLE alg_prd.dwd_forecast_material_classify_features_di_v1
ADD COLUMNS (day_of_week STRING COMMENT '一周第几天');


desc alg_prd.dwd_forecast_material_classify_features_di_v1;

