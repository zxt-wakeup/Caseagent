--odps sql 
--********************************************************************--
--创建时间:2024-08-06 16:38:20
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.liujie_002 LIFECYCLE 1 AS 
SELECT 
    store_name,material_code,material_name,parent_category_name,ds,inventory,reduce_sale_out,order_date_recommend
    ,order_date_real_order
    ,ABS(ROUND(IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out),2)) AS recommend_seal_out_diff
    ,IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) AS is_recommend_seal_out
    ,ROUND((inventory + (order_date_recommend - order_date_real_order)) / reduce_sale_out,2) AS recommend_turn_day
    ,ABS(ROUND(IF((inventory - reduce_sale_out)>0,0,inventory - reduce_sale_out),2)) AS seal_out_diff
    ,IF((inventory - reduce_sale_out)>0,0,1) AS is_seal_out
    ,ROUND(inventory / reduce_sale_out,2) AS turn_day
FROM 
    alg_prd.ads_seal_stock_all_index_di a 
WHERE 
    ds >= '20240722' AND ds <= '20240804'
-- AND EXISTS 
--         (SELECT  1
--         FROM uat.liuj_20240812 b 
--         WHERE a.store_name = b.store_name AND a.material_code = b.material_code
--         )
AND EXISTS 
        (SELECT  1
        FROM    alg_prd.dwd_scm_sales_order_task_forecast_hf b 
        WHERE   ds = '2024080617'
        AND a.shop_id = b.shop_id AND a.material_code = b.material_code
        )
-- AND IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) = 1
;

TRUNCATE TABLE uat.liuj_20240812;


;
SELECT * FROM uat.liuj_20240812;

WITH table1 AS
    (SELECT 
        store_name,material_code,material_name,parent_category_name,ds
        ,ROW_NUMBER() OVER(PARTITION BY store_name,material_code ORDER BY ds) rn 
    FROM 
        alg_prd.ads_seal_stock_all_index_di a 
    WHERE 
        ds >= '20240722' AND ds <= '20240804'
    AND EXISTS 
        (SELECT  1
        FROM    alg_prd.dwd_scm_sales_order_task_forecast_hf b 
        WHERE   ds = '2024080617'
        AND a.shop_id = b.shop_id AND a.material_code = b.material_code
        )
    AND IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) = 1
    AND inventory >= 0
    )
,TABLE2 AS 
    (SELECT 
        store_name,material_code,material_name,parent_category_name
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),-CAST(rn AS INT),'dd'),'yyyymmdd') AS flag
        ,COUNT(1) AS lianxu_num
    FROM 
        table1
    GROUP BY 
        store_name,material_code,material_name,parent_category_name
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),-CAST(rn AS INT),'dd'),'yyyymmdd')
    HAVING COUNT(1) > 1
    )
,TABLE3 AS
(SELECT 
    store_name,material_code,material_name,parent_category_name
    ,MAX(lianxu_num) AS lianxu_num
FROM 
    TABLE2 
GROUP BY 
    store_name,material_code,material_name,parent_category_name)
-- SELECT * FROM TABLE3

SELECT 
    store_name,material_code,material_name,parent_category_name,ds,inventory,reduce_sale_out,order_date_recommend
    ,order_date_real_order
    ,ABS(ROUND(IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out),2)) AS recommend_seal_out_diff
    ,IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) AS is_recommend_seal_out
    ,ROUND((inventory + (order_date_recommend - order_date_real_order)) / reduce_sale_out,2) AS recommend_turn_day
    ,ABS(ROUND(IF((inventory - reduce_sale_out)>0,0,inventory - reduce_sale_out),2)) AS seal_out_diff
    ,IF((inventory - reduce_sale_out)>0,0,1) AS is_seal_out
    ,ROUND(inventory / reduce_sale_out,2) AS turn_day
FROM 
    alg_prd.ads_seal_stock_all_index_di a 
WHERE 
    ds >= '20240722' AND ds <= '20240804'
AND EXISTS 
        (SELECT  1
        FROM TABLE3 b 
        WHERE a.store_name = b.store_name AND a.material_code = b.material_code
        AND b.lianxu_num = 5
        )
AND inventory >=0
;