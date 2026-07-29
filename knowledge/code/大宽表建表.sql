--odps sql 
--********************************************************************--
--创建时间:2023-08-25 15:09:37
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table IF EXISTS alg_prd.ads_algo_material_inventory_turnover_analysis_di;
CREATE TABLE alg_prd.ads_algo_material_inventory_turnover_analysis_di(
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名称",
	store_type  STRING COMMENT "门店类型",
	parent_category_name  STRING COMMENT "父类名",
	category_name  STRING COMMENT "分类名",
	material_code  STRING COMMENT "物料code",
	material_name  STRING COMMENT "物料名称",
	material_unit  STRING COMMENT "物料单位",
	fc_list  STRING COMMENT "预测值",
	recommendnum  STRING COMMENT "推荐值",
	real_ship_num  STRING COMMENT "实际下单值",
	real_ship_num_with_spec STRING COMMENT "实际下单值(基本单位)",
	sale_quantity  STRING COMMENT "销量",
	total_reduce_sale_num_today STRING COMMENT "总出库（转单位后）",
    reduce_sale_num_today STRING COMMENT "销售出库（转单位后）",
    scm_collect_num_today STRING COMMENT "领用出库（转单位后）",
	surplus_available_stock STRING COMMENT "当日8点库存水平",
	change_amount STRING COMMENT "盘差",
	sorting_inventory STRING COMMENT "盘点时库存",
	is_weekend STRING COMMENT "是否工作日",
	receive_time STRING COMMENT "收货日期",
    order_date STRING COMMENT "订货日"
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料维度大宽表');

drop table IF EXISTS alg_prd_dev.ads_algo_material_inventory_turnover_analysis_di;
CREATE TABLE alg_prd_dev.ads_algo_material_inventory_turnover_analysis_di(
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名称",
	store_type  STRING COMMENT "门店类型",
	parent_category_name  STRING COMMENT "父类名",
	category_name  STRING COMMENT "分类名",
	material_code  STRING COMMENT "物料code",
	material_name  STRING COMMENT "物料名称",
	material_unit  STRING COMMENT "物料单位",
	fc_list  STRING COMMENT "预测值",
	recommendnum  STRING COMMENT "推荐值",
	real_ship_num  STRING COMMENT "实际下单值",
	sale_quantity  STRING COMMENT "销量",
    total_reduce_sale_num_today STRING COMMENT "总出库（转单位后）",
    reduce_sale_num_today STRING COMMENT "销售出库（转单位后）",
    scm_collect_num_today STRING COMMENT "领用出库（转单位后）",
	surplus_available_stock STRING COMMENT "当日8点库存水平",
	change_amount STRING COMMENT "盘差",
	sorting_inventory STRING COMMENT "盘点时库存",
	is_weekend STRING COMMENT "是否工作日",
    order_date STRING COMMENT "订货日"
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料维度大宽表-灰度');

SELECT * FROM 
alg_prd_dev.ads_algo_material_inventory_turnover_analysis_di
WHERE ds='20230822'
LIMIT 10;