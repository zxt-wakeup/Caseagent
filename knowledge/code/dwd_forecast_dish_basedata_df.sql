--odps sql 
--********************************************************************--
--创建时间:2025-12-31 15:45:45
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_dish_basedata_df(
--     pos_store_id STRING COMMENT 'pos门店id',
-- 	dish_unicode STRING COMMENT '菜品唯一编码',
-- 	sale_quantity BIGINT COMMENT '销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品销量源数据');

insert overwrite table argo_2.dwd_forecast_dish_basedata_df PARTITION (ds = '${bizdate}')
SELECT 
    a.pos_store_id
    ,a.dish_unicode
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM (
    SELECT
        pos_store_id,dish_unicode,mdm_dish_id
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1','2')
        AND is_delete = 'N' 
        AND ds = '${bizdate}'
) a 
LEFT JOIN (
    SELECT
        dish_connect_stan_id
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
    FROM edw_prd.dws_trd_dish_sale_shop_di
    WHERE ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id  
) b
ON a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.pos_store_id
    ,a.dish_unicode
;