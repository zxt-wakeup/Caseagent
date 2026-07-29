--odps sql 
--********************************************************************--
--创建时间:2023-08-30 14:35:33
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM alg_prd_dev.dwd_forecast_dish_sale_ratio_model_di
WHERE ds = 20230826
;



dwd_forecast_dish_table_ratio_model_di


CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_dish_table_ratio_model_di(
	store_code STRING COMMENT '门店编码',
	dish_unicode STRING COMMENT '菜品唯一编码',
	dish_type_children_code STRING COMMENT '菜品小类编码',
	forecast_date STRING COMMENT '预测日期',
	forecast_ratio STRING COMMENT '预测菜品销量点击率',
	calc_log STRING COMMENT '预测日志',
	`version` STRING COMMENT '版本号'
) 
PARTITIONED BY (ds STRING,
	source STRING COMMENT '类型：hw/lgbm等') 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量点击率预测结果(算法)');