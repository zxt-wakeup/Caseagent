-----动促自备成品20220301至今数据
WITH temp_name AS (
    SELECT SUM(t_this.pay_quantity) AS pay_quantity_this
            ,SUM(t_last.pay_quantity) AS pay_quantity_last
            ,SUM(CASE
                WHEN t_this.standard_name = '半份' THEN t_this.pay_quantity
                ELSE 0
             END) AS 半份销量
            ,SUM(CASE
                WHEN  t_this.standard_name != '半份' THEN t_this.pay_quantity
                ELSE 0
             END) AS 非半份销量
            ,SUM(CASE
                WHEN t_this.standard_name = '半份' THEN t_last.pay_quantity
                ELSE 0
             END) AS 昨日半份销量
            ,SUM(CASE
                WHEN  t_this.standard_name != '半份' THEN t_last.pay_quantity
                ELSE 0
             END) AS 昨日非半份销量
            ,SUM(CASE
                WHEN t_this.is_self_prepare = 'self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 自备菜门店销量
            ,SUM(CASE
                WHEN  t_this.is_self_prepare = 'no_self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 成品菜门店销量
            ,SUM(CASE
                WHEN  t_this.standard_name = '半份' AND t_this.is_self_prepare = 'self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS  自备菜门店半份销量
            ,SUM(CASE
                WHEN  t_this.standard_name != '半份' AND t_this.is_self_prepare = 'self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS  自备菜门店非半份销量
            ,SUM(CASE
                WHEN  t_this.standard_name = '半份' AND t_this.is_self_prepare = 'no_self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 成品菜门店半份销量
            ,SUM(CASE
                WHEN  t_this.standard_name != '半份' AND t_this.is_self_prepare = 'no_self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 成品菜门店非半份销量
            ,SUM(CASE
                WHEN t_this.dish_type_parent_name IN ('素菜','荤菜','特色菜','卤味菜','季节精选') THEN t_this.pay_quantity
                ELSE 0
             END) AS 菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name NOT IN ('素菜','荤菜','特色菜','卤味菜','季节精选') THEN t_this.pay_quantity
                ELSE 0
             END) AS 非菜品类销量
            ,SUM(CASE
                WHEN t_this.dish_type_parent_name IN ('素菜','荤菜','特色菜','卤味菜','季节精选') THEN t_last.pay_quantity
                ELSE 0
             END) AS 昨日菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name NOT IN ('素菜','荤菜','特色菜','卤味菜','季节精选') THEN t_last.pay_quantity
                ELSE 0
             END) AS 昨日非菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name IN ('素菜','荤菜','特色菜','卤味菜','季节精选') AND t_this.is_self_prepare = 'self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 自备菜门店菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name NOT IN ('素菜','荤菜','特色菜','卤味菜','季节精选') AND t_this.is_self_prepare = 'self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 自备菜门店非菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name IN ('素菜','荤菜','特色菜','卤味菜','季节精选') AND t_this.is_self_prepare = 'no_self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 成品菜门店菜品类销量
            ,SUM(CASE
                WHEN  t_this.dish_type_parent_name NOT IN ('素菜','荤菜','特色菜','卤味菜','季节精选') AND t_this.is_self_prepare = 'no_self_prepare' THEN t_this.pay_quantity
                ELSE 0
             END) AS 成品菜门店非菜品类销量
    FROM(    
        SELECT 'self_prepare' AS is_self_prepare -- 是否自备菜门店
                ,store_code
                ,standard_name
                ,dish_type_parent_name
                ,SUM(pay_quantity_zj+pay_quantity_sys) AS pay_quantity -- 实际促销数量
        FROM ads_itm_self_prepare_dish_task_detail_mi
        GROUP BY store_code ,standard_name,dish_type_parent_name
        UNION 
        SELECT 'no_self_prepare' AS is_self_prepare -- 是否自备菜门店
                ,store_code
                ,standard_name
                ,dish_type_parent_name
                ,SUM(pay_quantity) AS pay_quantity  -- 实际促销数量
        FROM ads_itm_dish_sale_task_shop_mi
        GROUP BY store_code ,standard_name,dish_type_parent_name
    )t_this
    LEFT OUTER JOIN(
        SELECT 'self_prepare' AS is_self_prepare -- 是否自备菜门店
                ,store_code
                ,standard_name
                ,dish_type_parent_name
                ,SUM(pay_quantity_zj+pay_quantity_sys) AS pay_quantity -- 实际促销数量
        FROM ads_itm_self_prepare_dish_task_detail_mi
        GROUP BY store_code ,standard_name,dish_type_parent_name
        UNION 
        SELECT 'no_self_prepare' AS is_self_prepare -- 是否自备菜门店
                ,store_code
                ,standard_name
                ,dish_type_parent_name
                ,SUM(pay_quantity) AS pay_quantity  -- 实际促销数量
        FROM ads_itm_dish_sale_task_shop_mi
        GROUP BY store_code ,standard_name,dish_type_parent_name
    )t_last
    ON t_this.store_code = t_last.store_code
        AND t_this.standard_name = t_last.standard_name
        AND t_this.dish_type_parent_name = t_last.dish_type_parent_name
)
SELECT '不同规格的促销数量' AS 一级指标
        ,'半份规格' AS 二级指标
        ,半份销量 / pay_quantity_this AS 全国占比
        ,半份销量 / pay_quantity_this - 昨日半份销量 / pay_quantity_last AS 环比量
        ,成品菜门店半份销量 / 成品菜门店销量 AS 成品菜门店占比
        ,自备菜门店半份销量 / 自备菜门店销量 AS 自备菜门店占比
FROM temp_name
UNION
SELECT '不同规格的促销数量' AS 一级指标
        ,'其他规格' AS 二级指标
        ,非半份销量 / pay_quantity_this AS 全国占比
        ,非半份销量 / pay_quantity_this - 非半份销量 / pay_quantity_last AS 环比量
        ,成品菜门店非半份销量 / 成品菜门店销量 AS 成品菜门店占比
        ,自备菜门店非半份销量 / 自备菜门店销量 AS 自备菜门店占比
FROM temp_name
UNION 
SELECT '不同品类的促销数量' AS 一级指标
        ,'菜品类' AS 二级指标
        ,菜品类销量 / pay_quantity_this AS 全国占比
        ,菜品类销量 / pay_quantity_this - 昨日菜品类销量 / pay_quantity_last AS 环比量
        ,成品菜门店菜品类销量 / 成品菜门店销量 AS 成品菜门店占比
        ,自备菜门店菜品类销量 / 自备菜门店销量 AS 自备菜门店占比
FROM temp_name
UNION
SELECT '不同品类的促销数量' AS 一级指标
        ,'非菜品类' AS 二级指标
        ,非菜品类销量 / pay_quantity_this AS 全国占比
        ,非菜品类销量 / pay_quantity_this - 昨日非菜品类销量 / pay_quantity_last AS 环比量
        ,成品菜门店非菜品类销量 / 成品菜门店销量 AS 成品菜门店占比
        ,自备菜门店非菜品类销量 / 自备菜门店销量 AS 自备菜门店占比
FROM temp_name
;