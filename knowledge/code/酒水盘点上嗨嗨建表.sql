--odps sql 
--********************************************************************--
--创建时间:2024-08-29 10:45:35
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_trd_material_inventory_detail_tohihi_di(
	data_id STRING COMMENT '数据id',
	 data_time STRING COMMENT '盘点时间',
	 store_name STRING COMMENT '门店名称',
	 store_code STRING COMMENT '门店code',
	 manager_region_name STRING COMMENT '大区经理',
	 is_check STRING COMMENT '是否盘点',
	 should_check STRING COMMENT '是否应该盘点',
	 should_check_manual STRING COMMENT '是否配置该门店需要盘点',
	 total_less_amonut DOUBLE COMMENT '盘差量',
	 total_more_amonut DOUBLE COMMENT '盘盈量',
	 total_diff_amonut DOUBLE COMMENT '总盘差',
	 total_less_money DOUBLE COMMENT '盘差金额',
	 total_more_money DOUBLE COMMENT '盘盈金额',
	 total_diff_money DOUBLE COMMENT '总盘差金额',
	 etl_time STRING COMMENT 'etl_time',
	 city_name STRING COMMENT '城市'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='门店酒水盘点上嗨嗨');




 ALTER TABLE alg_prd.ads_trd_material_inventory_detail_tohihi_di DROP PARTITION (ds='20240827');
