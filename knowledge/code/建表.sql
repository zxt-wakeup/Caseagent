--odps sql 
--********************************************************************--
--创建时间:2023-09-20 10:45:10
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


drop table if EXISTS alg_prd.ads_dish_material_gross_profit_di;
CREATE TABLE alg_prd.ads_dish_material_gross_profit_di(
	busi_date  STRING COMMENT "销售日",
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名",
	pos_store_id  STRING COMMENT "门店code",
	sap_store_id  STRING COMMENT "门店code",
	dish_type_children_code  STRING COMMENT "菜品分类code",
	dish_type_children_name  STRING COMMENT "菜品分类",
	dish_code  STRING COMMENT "菜品编码",
	dish_name  STRING COMMENT "菜品",
    dish_unicode  STRING COMMENT "菜品唯一编码",
	sale_quantity  STRING COMMENT "销量",
	sale_price STRING COMMENT "销售额",
	material_code  STRING COMMENT "物料",
	stock_usage  STRING COMMENT "库存单位名称",
	stock_usage_total  STRING COMMENT "库存单位code",
	rate  STRING COMMENT "物料占比",
	material_cost_price  STRING COMMENT "物料成本",
	total_reduce_sale_num_today  STRING COMMENT "出库数量",
	material_usage  STRING COMMENT "菜品出库名称"
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品毛利底表');



drop table if EXISTS alg_prd.ads_dish_material_gross_profit_rate_di;
CREATE TABLE alg_prd.ads_dish_material_gross_profit_rate_di(
	busi_date  STRING COMMENT "销售日",
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名",
	dish_type_children_code  STRING COMMENT "菜品分类code",
	dish_type_children_name  STRING COMMENT "菜品分类",
	dish_code  STRING COMMENT "菜品编码",
	dish_name  STRING COMMENT "菜品",
    dish_unicode  STRING COMMENT "菜品唯一编码",
	material_code  STRING COMMENT "物料",
	single_sale_price  STRING COMMENT "实际售价",
	single_sale_price_consumption  STRING COMMENT "实际售价(税后)",
	fact_cost_price  STRING COMMENT "实际成本",
	theroy_cost_price  STRING COMMENT "理论成本",
	fact_profit_rate  STRING COMMENT "实际毛利率",
	theroy_profit_rate  STRING COMMENT "理论毛利率",
	theore_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	actual_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)"
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品毛利率表');




drop table if EXISTS alg_prd.ads_dish_material_gross_profit_rate2_di;
CREATE TABLE alg_prd.ads_dish_material_gross_profit_rate2_di(
	busi_date  STRING COMMENT "销售日",
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名",
	dish_type_children_code  STRING COMMENT "菜品分类code",
	dish_type_children_name  STRING COMMENT "菜品分类",
	dish_code  STRING COMMENT "菜品编码",
	dish_name  STRING COMMENT "菜品",
	material_code  STRING COMMENT "物料",
	single_sale_price  STRING COMMENT "实际售价",
	single_sale_price_consumption  STRING COMMENT "实际售价(税后)",
	fact_cost_price  STRING COMMENT "实际成本",
	theroy_cost_price  STRING COMMENT "理论成本",
	fact_profit_rate  STRING COMMENT "实际毛利率",
	theroy_profit_rate  STRING COMMENT "理论毛利率",
	theore_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	actual_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)"
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品毛利率表(整份)');




CREATE TABLE alg_prd.ads_dish_material_gross_profit_rate3_di(
	busi_date  STRING COMMENT "销售日",
	store_code  STRING COMMENT "门店code",
	store_name  STRING COMMENT "门店名",
	dish_type_children_code  STRING COMMENT "菜品分类code",
	dish_type_children_name  STRING COMMENT "菜品分类",
	dish_code  STRING COMMENT "菜品编码",
	dish_name  STRING COMMENT "菜品",
	material_code  STRING COMMENT "物料",
	fact_profit_rate  STRING COMMENT "实际毛利率",
	theroy_profit_rate  STRING COMMENT "理论毛利率",
	single_sale_price  STRING COMMENT "实际售价",
	single_sale_price_consumption  STRING COMMENT "实际售价(税后)",
	fact_cost_price  STRING COMMENT "实际成本",
	theroy_cost_price  STRING COMMENT "理论成本",
	total_reduce_sale_num_today  STRING COMMENT "实际出库",
	material_cost_price  STRING COMMENT "mbew成本单价",
	sale_price  STRING COMMENT "单天销售",
	sale_quantity  STRING COMMENT "单天销量",
	actual_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	theore_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	price  STRING COMMENT "售价",
	dish_price  STRING COMMENT "单价(税后)",
	pay_quantity_conv  STRING COMMENT "销量（折后）",
	after_tax_income  STRING COMMENT "税后总收入",
	theore_cost  STRING COMMENT "理论成本",
	actual_cost  STRING COMMENT "实际成本",
	cost_price  STRING COMMENT "成本单价",
	theore_consumption_weight  STRING COMMENT "理论耗用份量",
	actual_consumption_weight  STRING COMMENT "实际耗用份量",
	product_weight  STRING COMMENT "出品份量",
	material_loss_rate  STRING COMMENT "菜品损耗率",
	material_foaming_rate  STRING COMMENT "菜品泡发率"
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品毛利率表(整份)');



drop table if EXISTS alg_prd.ads_dish_material_gross_profit_rate_mi;
CREATE TABLE alg_prd.ads_dish_material_gross_profit_rate_mi(
	month_date  STRING COMMENT "销售日",
	dish_code  STRING COMMENT "菜品编码",
	dish_name  STRING COMMENT "菜品",
	material_code  STRING COMMENT "物料",
	fact_profit_rate  STRING COMMENT "实际毛利率",
	theroy_profit_rate  STRING COMMENT "理论毛利率",
	single_sale_price  STRING COMMENT "实际售价",
	single_sale_price_consumption  STRING COMMENT "实际售价(税后)",
	fact_cost_price  STRING COMMENT "实际成本",
	theroy_cost_price  STRING COMMENT "理论成本",
	total_reduce_sale_num_today  STRING COMMENT "实际出库",
	material_cost_price  STRING COMMENT "mbew成本单价",
	sale_price  STRING COMMENT "单天销售",
	sale_quantity  STRING COMMENT "单天销量",
	actual_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	theore_gross_profit_caiwu  STRING COMMENT "理论毛利率(财务)",
	price  STRING COMMENT "售价",
	dish_price  STRING COMMENT "单价(税后)",
	pay_quantity_conv  STRING COMMENT "销量（折后）",
	after_tax_income  STRING COMMENT "税后总收入",
	theore_cost  STRING COMMENT "理论成本",
	actual_cost  STRING COMMENT "实际成本",
	cost_price  STRING COMMENT "成本单价",
	theore_consumption_weight  STRING COMMENT "理论耗用份量",
	actual_consumption_weight  STRING COMMENT "实际耗用份量",
	product_weight  STRING COMMENT "出品份量",
	material_loss_rate  STRING COMMENT "菜品损耗率",
	material_foaming_rate  STRING COMMENT "菜品泡发率",
	consumption_rate  STRING COMMENT "税率"
)
PARTITIONED BY (ms STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品毛利率表(整份月表)');


-- 更新ods
ALTER TABLE alg_prd.ads_dish_material_gross_profit_rate3_di
ADD COLUMNS (consumption_rate DOUBLE COMMENT '菜品税率');