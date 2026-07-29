--odps sql 
--********************************************************************--
--创建时间:2026-01-14 17:38:19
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
select  order_id,
        store_name,
        pos_store_id,
        REPLACE(SUBSTR(order_time,1,10),'-','') as order_time,
        dish_code,
        dish_unicode,
        dish_name,
        dish_quantity,
        dish_unit_name,
        pkg_code,
        pkg_name
 from argo_2.dwd_ipms_dish_sales_df
where ds = MAX_PT('argo_2.dwd_ipms_dish_sales_df')
and REPLACE(SUBSTR(order_time,1,10),'-','') >= '${bizdate}'
and sku_type = 'package'

)
insert overwrite table argo_2.ads_yq_dish_pkg_nums_df partition(ds='${bizdate}')
SELECT 
    store_name,
    pos_store_id,
    order_time,
    pkg_code,
    pkg_name,
    COUNT(DISTINCT order_id) AS pkg_sale_count
FROM table1
GROUP BY 
    store_name,
    pos_store_id,
    order_time,
    pkg_code,
    pkg_name
ORDER BY 
    order_time DESC,
    store_name,
    pkg_sale_count DESC


;


-- ;
-- CREATE TABLE IF NOT EXISTS argo_2.ads_yq_dish_pkg_nums_df(
-- 	 store_name STRING COMMENT '门店名称',
-- 	 pos_store_id STRING COMMENT 'pos门店id',
--      order_time STRING COMMENT '下单日期',
-- 	 pkg_code STRING COMMENT '套餐编码',
-- 	 pkg_name STRING COMMENT '套餐名称',
-- 	 pkg_sale_count BIGINT COMMENT '套餐售卖数量'
	
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='焰请套餐销量数据');


