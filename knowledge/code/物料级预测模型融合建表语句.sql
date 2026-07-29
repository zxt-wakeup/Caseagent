--odps sql 
--********************************************************************--
--创建时间:2023-07-14 15:25:35
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




drop table IF EXISTS alg_prd.dws_forecast_material_sale_result_di;
CREATE TABLE alg_prd.dws_forecast_material_sale_result_di(
	store_code  STRING  COMMENT "门店编码",
    material_code   STRING  COMMENT "物料编码",
    material_name   STRING  COMMENT "物料名称",
    stock_unit  STRING  COMMENT "库存名称",
    biz_date    STRING  COMMENT "销售日",
    forecast_qty    FLOAT   COMMENT "预测量",
    forecast_version    STRING  COMMENT "版本",
    source  STRING  COMMENT "来源",
    calc_date   STRING  COMMENT "计算日",
    etl_time    STRING  COMMENT "数据时间",
    flag    INT COMMENT ""
) 
PARTITIONED BY (
    ds STRING,
    parent_category_id STRING 
    ) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='原料维度销量预测融合表');

drop table IF EXISTS alg_prd.ads_forecast_final_sale_data_hi;
CREATE TABLE alg_prd.ads_forecast_final_sale_data_hi(
	store_code  STRING  COMMENT "门店编码",
    material_code   STRING  COMMENT "物料编码",
    material_name   STRING  COMMENT "物料名称",
    stock_unit  STRING  COMMENT "库存名称",
    biz_date    STRING  COMMENT "销售日",
    forecast_qty    FLOAT   COMMENT "预测量",
    forecast_version    STRING  COMMENT "版本",
    source  STRING  COMMENT "来源",
    calc_date   STRING  COMMENT "计算日",
    etl_time    STRING  COMMENT "数据时间",
    flag    INT COMMENT ""
) 
PARTITIONED BY (
    ds STRING
    ) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='小时级考虑物料状态的销量预测结果');

drop table IF EXISTS alg_prd.ads_forecast_final_sale_data_hi;
CREATE TABLE alg_prd.ads_forecast_final_sale_data_hi(
	store_code  STRING  COMMENT "门店编码",
    material_code   STRING  COMMENT "物料编码",
    material_name   STRING  COMMENT "物料名称",
    stock_unit  STRING  COMMENT "库存名称",
    biz_date    STRING  COMMENT "销售日",
    forecast_qty    FLOAT   COMMENT "预测量",
    forecast_version    STRING  COMMENT "版本",
    source  STRING  COMMENT "来源",
    calc_date   STRING  COMMENT "计算日",
    etl_time    STRING  COMMENT "数据时间",
    flag    INT COMMENT ""
) 
PARTITIONED BY (
    ds STRING
    ) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='小时级考虑物料状态的销量预测结果');