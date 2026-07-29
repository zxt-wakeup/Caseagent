--odps sql 
--********************************************************************--
--创建时间:2023-08-02 10:44:50
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table IF EXISTS alg_prd.src_algo_material_recommend_thaw_time_df;
CREATE TABLE alg_prd.src_algo_material_recommend_thaw_time_df(
	material_name STRING COMMENT '映射物料名称',
	material_code STRING COMMENT '映射物料编码',
	stockpile_type STRING COMMENT '存储类别',
	thaw_time STRING COMMENT '可用日'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='试点物料可用日配置表');

desc alg_prd.src_algo_material_recommend_thaw_time_df;

select * from alg_prd.src_algo_material_recommend_thaw_time_df where ds='20230802';

-- 更新表注释
ALTER TABLE alg_prd.src_algo_material_forecast_std_cv_data CHANGE  COLUMN parent_category_name `parent_category_name` string COMMENT '分类编码';


drop table IF EXISTS alg_prd.ads_forecast_dish_sale_data_fusion_di;
CREATE TABLE alg_prd.ads_forecast_dish_sale_data_fusion_di(
	store_code STRING COMMENT '门店编码',
	material_code STRING COMMENT '物料编码',
	fc_list STRING COMMENT '未来n天预测值'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='开货所用的预测标准差数据');

SELECT * from alg_prd.src_algo_material_forecast_std_cv_data WHERE ds='20230814';

SELECT * from alg_prd.ads_forecast_dish_sale_data_fusion_di WHERE ds=MAX_PT ('alg_prd.ads_forecast_dish_sale_data_fusion_di');


drop table IF EXISTS alg_prd.src_algo_material_recommend_ortools_constraint_df;
CREATE TABLE alg_prd.src_algo_material_recommend_ortools_constraint_df(
	constraint_id  STRING COMMENT "约束条件id",
	constraint_type  STRING COMMENT "约束类型/名称",
	whether_split_store  STRING COMMENT "是否拆分门店",
	store_code  STRING COMMENT "门店list",
	whether_split_material  STRING COMMENT "是否拆分物料",
	material_code  STRING COMMENT "物料list",
	constraint_param  STRING COMMENT "约束参数",
	constraint_symbol  STRING COMMENT "约束符号",
	constraint_values  STRING COMMENT "约束值",
	must_or_not  STRING COMMENT "是否必须",
	creat_time  STRING COMMENT "创建时间",
	effective_time  STRING COMMENT "生效时间",
	failure_time STRING COMMENT "失效时间"
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='运筹约束条件数据');

SELECT * from alg_prd.src_algo_material_recommend_ortools_constraint_df WHERE ds='20230818' limit 10;

drop table if EXISTS alg_prd.src_algo_material_recommend_inventory_level_store_list_df;
CREATE TABLE alg_prd.src_algo_material_recommend_inventory_level_store_list_df(
	store_codes  STRING COMMENT "门店",
	material_codes  STRING COMMENT "物料",
	material_name  STRING COMMENT "物料名",
	inventory_level  STRING COMMENT "水位",
	inventory_level_unit  STRING COMMENT "水位单位",
	order_num  STRING COMMENT "订货量",
	order_num_unit  STRING COMMENT "订货单位",
	order_type  STRING COMMENT "订货方式",
	inventory_level_unit_code STRING  COMMENT '水位线单位代码',
	order_num_unit_code STRING  COMMENT '订货单位代码'
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='水位线订货法白名单');

ALTER TABLE alg_prd.src_algo_material_recommend_inventory_level_store_list_df
ADD COLUMNS (
inventory_level_unit_code STRING  COMMENT '水位线单位代码',
order_num_unit_code STRING  COMMENT '订货单位代码'
)
;

DESC alg_prd.src_algo_material_recommend_inventory_level_store_list_df;

drop table if EXISTS alg_prd.src_algo_material_recommend_non_daily_store_leading_time_df;
CREATE TABLE alg_prd.src_algo_material_recommend_non_daily_store_leading_time_df(
	store_name  STRING COMMENT "门店名",
	store_code  STRING COMMENT "门店",
	material_name  STRING COMMENT "物料名",
	material_code  STRING COMMENT "物料",
	non_daily_leading_time  STRING COMMENT "到货周期"
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='非日配门店到货周期');

