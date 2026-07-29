--odps sql 
--********************************************************************--
--创建时间:2026-01-14 16:21:52
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
select order_id,store_name,data_state,
        pos_store_id,
        REPLACE(SUBSTR(order_time,1,10),'-','') as order_time,
        dish_code,
        dish_unicode,
        dish_name,
        dish_quantity,
        dish_unit_name
 from argo_2.dwd_ipms_dish_sales_df
where ds = MAX_PT('argo_2.dwd_ipms_dish_sales_df')
and REPLACE(SUBSTR(order_time,1,10),'-','') >= '${bizdate}'

)
insert overwrite table argo_2.ads_yq_dish_sales_num_df partition(ds='${bizdate}')
select 
    store_name,
    pos_store_id,
    order_time,
    dish_code,
    dish_unicode,
    dish_name,
    sum(dish_quantity) as sale_qty,
    dish_unit_name
    from table1

group by store_name,
    pos_store_id,
    order_time,
    dish_code,
    dish_unicode,
    dish_name,
    dish_unit_name
;




-- CREATE TABLE IF NOT EXISTS argo_2.ads_yq_dish_sales_num_df(
-- 	 store_name STRING COMMENT '门店名称',
-- 	 pos_store_id STRING COMMENT 'pos门店id',
--      order_time STRING COMMENT '下单日期',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 sale_qty BIGINT COMMENT '菜品数量',
-- 	 dish_unit_name STRING COMMENT '菜品单位名称'
	
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品销量数据');