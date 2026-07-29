--odps sql 
--********************************************************************--
-- 便利蜂智能开货分享课后作业
-- 本期作业：​
-- 库存管理经常对SKU使用ABC分类法：把商品或物料按价值从高到低排序，从最高价值的商品开始，计算累计价值，排名在前70%的商品记为A类品，中间20%记为B类品，最后10%的商品记为C类品，​
-- ​
-- 假如用营业收入来衡量价值（销售额x单价，不考虑折扣，送菜），从全北京门店 2023年1月的销售数据里，计算所有菜品里A类品有哪些，B类品有哪些，C类品有哪些，按排序返回。​
-- 注：​
-- 1.数据源为 edw_prd.dwd_trd_order_di 表​
-- 2.只计算如下分类：('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')​
-- 3.排序后在A/B，B/C分界线上的菜品，算作前一档​
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH dish_sale AS 
    (SELECT 
        dish_code
        ,CAST(SUM(NVL(dish_price,0)*NVL(quantity,0)) AS DOUBLE) 
            AS quantity
        ,SUM(CAST(SUM(NVL(dish_price,0)*NVL(quantity,0)) AS DOUBLE)) OVER(PARTITION BY 1 ORDER BY (CAST(SUM(NVL(dish_price,0)*NVL(quantity,0)) AS DOUBLE)) DESC) 
            AS acc_quantity
        ,SUM(CAST(SUM(NVL(dish_price,0)*NVL(quantity,0)) AS DOUBLE)) OVER(PARTITION BY 1) 
            AS all_quantity
    FROM 
        edw_prd.dwd_trd_order_di
    WHERE 
        SUBSTR(ds,1,6) = '202301'
    AND store_name LIKE '北京%'
    AND dish_connect_stan_id IS NOT NULL 
    GROUP BY 
        dish_code
    )
, dish_name AS 
    (SELECT 
        dish_code,dish_name
    FROM 
        (SELECT 
            dish_code,dish_name
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY dish_name) rn
        FROM 
            cmdm.dim_itm_dish
        WHERE 
            ds = MAX_PT ('cmdm.dim_itm_dish') 
        GROUP BY 
            dish_code,dish_name
        )
    WHERE 
        rn = 1
    )
SELECT 
    dish_name
        AS 菜品编码
    ,ROUND(quantity,2)
        AS 菜品价值
    ,ROUND(acc_quantity,2) 
        AS 菜品累加价值
    ,ROUND((acc_quantity / all_quantity),2) 
        AS 菜品累加价值占比
    ,ROUND((acc_quantity / all_quantity) - (quantity/all_quantity),2) 
        AS 不包含本菜品的累加价值占比
    ,CASE 
        WHEN (acc_quantity / all_quantity) <= 0.7 THEN 'A'
        WHEN (acc_quantity / all_quantity) > 0.7 AND (acc_quantity / all_quantity) - (quantity/all_quantity) <= 0.7 THEN 'A'
        WHEN (acc_quantity / all_quantity) <= 0.9 THEN 'B'
        WHEN (acc_quantity / all_quantity) > 0.9 AND (acc_quantity / all_quantity) - (quantity/all_quantity) <= 0.9 THEN 'B'
        ELSE 'C'
    END flag
FROM 
    dish_sale a
LEFT JOIN 
    dish_name b 
ON  a.dish_code = b.dish_code
ORDER BY quantity DESC
;