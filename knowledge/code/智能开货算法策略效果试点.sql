--odps sql 
--********************************************************************--
--创建时间:2024-08-13 16:15:56
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

DROP TABLE uat.liujie_003;
CREATE TABLE uat.liujie_003 LIFECYCLE 1 AS 

WITH table1 AS 
    (SELECT 
        store_name,material_code,material_name,parent_category_name,ds,inventory,reduce_sale_out,order_date_recommend
        ,order_date_real_order
        ,inventory + (order_date_recommend - order_date_real_order) AS algo_inventory
        ,ABS(ROUND(IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out),2)) AS recommend_seal_out_diff
        ,IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) AS is_recommend_seal_out
        ,ROUND((inventory + (order_date_recommend - order_date_real_order)) / reduce_sale_out,2) AS recommend_turn_day
        ,ABS(ROUND(IF((inventory - reduce_sale_out)>0,0,inventory - reduce_sale_out),2)) AS seal_out_diff
        ,IF((inventory - reduce_sale_out)>0,0,1) AS is_seal_out
        ,ROUND(inventory / reduce_sale_out,2) AS turn_day
        ,IF(order_date_recommend = order_date_real_order,1,0) AS is_caina
    FROM 
        alg_prd.ads_seal_stock_all_index_di a 
    WHERE 
        ds >= '20240801' AND ds <= '20240812'
    AND EXISTS 
            (SELECT  1
            FROM    alg_prd.dwd_scm_sales_order_task_forecast_hf b 
            WHERE   ds = '2024081217'
            AND a.shop_id = b.shop_id AND a.material_code = b.material_code
            )
    AND inventory >= 0
    )
SELECT 
    store_name,material_code,material_name,parent_category_name
    ,SUM(is_recommend_seal_out) AS is_recommend_seal_out
    ,SUM(is_seal_out) AS is_seal_out
    ,ROUND(SUM(algo_inventory) / SUM(reduce_sale_out),2) AS recommend_turn_day
    ,ROUND(SUM(inventory) / SUM(reduce_sale_out),2) AS turn_day
    ,SUM(order_date_recommend) AS order_date_recommend
    ,SUM(order_date_real_order) AS order_date_real_order
    ,SUM(is_caina) AS caina_num
    ,COUNT(1) AS order_num
FROM 
    table1 
GROUP BY 
    store_name,material_code,material_name,parent_category_name
;

SELECT  *
            FROM    alg_prd.dwd_scm_sales_order_task_forecast_hf b 
            WHERE   ds = '2024081217'
AND shop_name = '杭州三十九店'