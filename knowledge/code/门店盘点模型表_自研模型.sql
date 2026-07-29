--odps sql 
--********************************************************************--
--创建时间:2023-06-20 10:44:30
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;






CREATE TABLE IF NOT EXISTS alg_prd.dwd_inventory_store_di(
	store_code STRING COMMENT '门店编码',
	pos_store_id STRING COMMENT 'pos门店id',
	store_name STRING COMMENT '门店名称',
    manager_region_id STRING COMMENT '大区经理编码',
    manager_region_name STRING COMMENT '大区经理名称',
    store_type STRING COMMENT '门店类别（大陆、非大陆）',
    city_name STRING COMMENT '城市名称',
    store_status_name STRING COMMENT '营业状态',
    buss_table_assess STRING COMMENT '考核桌数',
    material_code STRING COMMENT '物料编码',
    material_name STRING COMMENT '物料名称',
    parent_category_id STRING COMMENT '物料大类编码',
    parent_category_name STRING COMMENT '物料大类名称',
    category_id STRING COMMENT '物料小类编码',
    category_name STRING COMMENT '物料小类名称',
    inventory_date STRING COMMENT '业务日期(盘点日期yyyymmdd)',
    inventory_type STRING COMMENT '盘点类别编码',
    inventory_name STRING COMMENT '盘点类别名称(0盘亏/1盘盈/2正常)',
    inventory_diff DOUBLE COMMENT '盘差数量',
    etl_time DATETIME COMMENT '数据写入时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='进销存_门店盘点模型表');















数据写入时间
