--odps sql 
--********************************************************************--
--创建时间:2023-03-16 15:09:52
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--新品点击率表
WITH tmp AS (
SELECT 
dish_code
,dish_name
,dish_type_children_code
,dish_type_children_name
,shop_name
,SUM(quantity)/SUM(order_amount) AS sx_after_1week_click_rate
FROM 
(
SELECT--^
*
FROM 
( --^
SELECT  *
        ,ROW_NUMBER() OVER (PARTITION BY mdm_dish_id,sx_effect_time ORDER BY sale_date ) AS sx_after_day
FROM    (
            SELECT  mdm_dish_id
                    ,t0.dish_code
                    ,t0.dish_name
                    ,t1.store_code
                    ,t0.shop_name
                    ,t0.sx_create_time
                    ,t0.sx_effect_time
                    ,t1.dish_unicode
                    ,t1.dish_type_children_code
                    ,t1.dish_type_children_name
                    ,t1.is_sale
                    ,t1.ds
                    --,ROW_NUMBER() OVER (PARTITION BY t0.dish_code,t0.shop_code,t1.dish_unicode ORDER BY t1.ds ) AS rk
            FROM    (
                        SELECT  dish_code
                                ,dish_name 
                                ,shop_code
                                ,shop_name
                                ,sx_create_time
                                ,sx_effect_time
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上市表
                        WHERE   ds = ${bizdate}
                        AND     sx_status = 6
                        AND     market_foreign = 0 
                    ) t0
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,dish_code 
                                    ,store_code
                                    ,store_name
                                    ,dish_unicode
                                    ,dish_type_children_code
                                    ,dish_type_children_name
                                    ,is_sale
                                    ,is_delete
                                    ,ds
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds <= ${bizdate}
                            AND     is_delete = 'N'
                            AND     store_code IS NOT NULL
                            AND     store_name IS NOT NULL 
                        ) t1
            ON      t0.dish_code = t1.dish_code
            AND     t0.shop_name = t1.store_name
            AND     t1.ds >= TO_CHAR(t0.sx_effect_time,'yyyymmdd')
            AND     t1.ds <= TO_CHAR(DATEADD(t0.sx_effect_time,6,'dd'),'yyyymmdd')
            WHERE   t1.is_delete IS NOT NULL
        ) t3 --新品维度表
LEFT JOIN   (
                SELECT  dish_connect_stan_id
                        ,SUM(quantity) AS quantity
                        --,COUNT(DISTINCT pos_id) AS order_amount  --^
                        ,ds AS sale_date
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY dish_connect_stan_id
                         ,ds
            ) t4
ON      t4.dish_connect_stan_id = t3.mdm_dish_id
AND     t4.sale_date = t3.ds
WHERE   dish_connect_stan_id IS NOT NULL
AND     is_sale = 'Y' --可售
) a --^
LEFT JOIN (
                SELECT  --dish_connect_stan_id      --一个菜品一天的销量
                        --,SUM(quantity) AS quantity
                        store_name
                        ,COUNT(DISTINCT pos_id) AS order_amount
                        ,ds AS b_ds
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY store_name
                         ,ds
) b
ON b.store_name = a.shop_name
AND 
a.ds = b.b_ds ----^
) t5 
GROUP BY
dish_code
,dish_name
,dish_type_children_code
,dish_type_children_name
,shop_name
) -------------------------------------------------------------------------------------------------tmp
SELECT 
t16.dish_code
,t16.dish_name
,t16.dish_type_children_code
,t16.dish_type_children_name
,t16.shops
,t16.shop_amount
,t16.sx_after_1week_click_rate
,REPLACE(REPLACE(t17.same_dish_click_rate,CONCAT(',',t16.dish_name,':',t16.sx_after_1week_click_rate),''),CONCAT(t16.dish_name,':',t16.sx_after_1week_click_rate,','),'') AS same_dish_click_rate
FROM 
(
-----------------------------------------------------------------------------菜、类，归类店和店数1
SELECT 
t13.dish_code
,t13.dish_name
,t13.dish_type_children_code
,t13.dish_type_children_name
,CONCAT_WS(',',COLLECT_SET(t13.shop_name)) AS shops
,COUNT(DISTINCT shop_name) AS shop_amount
,AVG(t13.sx_after_1week_click_rate) AS sx_after_1week_click_rate
FROM 
tmp t13
LEFT JOIN 
(
------------------------------------------------------该店面该品类下旧品的点击率
SELECT 
dish_type_children_name
,store_name 
,dish_name
,click_rate1
FROM 
(
--替换
SELECT 
a.dish_name
,a.dish_type_children_name
,a.store_name 
,sum(a.quantity)/SUM(b.order_amount) AS click_rate1
FROM 
(
SELECT  --^
*
FROM 
(       --^
SELECT 
t9.mdm_dish_id
,t9.dish_name
,t9.store_name 
,t9.dish_type_children_name
,t9.is_sale
,t9.ds
FROM 
(
            SELECT  mdm_dish_id
                    ,t0.dish_code
                    ,t0.dish_name
                    ,t1.store_code
                    ,t0.shop_name
                    ,t0.sx_create_time
                    ,t0.sx_effect_time
                    ,t1.dish_unicode
                    ,t1.dish_type_children_code
                    ,t1.dish_type_children_name
                    ,t1.is_sale
                    ,t1.ds
            FROM    (
                        SELECT  dish_code
                                ,dish_name --,class2_code
                                --,class2_name
                                ,shop_code
                                ,shop_name
                                ,sx_create_time
                                ,sx_effect_time
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上市表
                        WHERE   ds = ${bizdate}
                        AND     sx_status = 6
                        AND     market_foreign = 0 
                    ) t0
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,dish_code --,dish_name
                                    ,store_code
                                    ,store_name
                                    ,dish_unicode
                                    ,dish_type_children_code
                                    ,dish_type_children_name
                                    ,is_sale
                                    ,is_delete
                                    ,ds
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds <= ${bizdate}
                            AND     is_delete = 'N'
                            AND     store_code IS NOT NULL
                            AND     store_name IS NOT NULL 
                        ) t1
            ON      t0.dish_code = t1.dish_code
            AND     t0.shop_name = t1.store_name
            AND      t1.ds >= TO_CHAR(t0.sx_effect_time,'yyyymmdd')
            AND     t1.ds <= TO_CHAR(DATEADD(t0.sx_effect_time,6,'dd'),'yyyymmdd')
            WHERE   t1.is_delete IS NOT NULL --新品维度表
            ) t8
            LEFT JOIN 
            -----------菜品维度表相同dish_type_children_name、ds的旧品、store_name
            (
                                    SELECT  mdm_dish_id
                                    ,dish_code
                                    ,dish_name
                                    ,store_code
                                    ,store_name
                                    ,dish_unicode
                                    ,dish_type_children_code
                                    ,dish_type_children_name
                                    ,is_sale
                                    ,is_delete
                                    ,ds
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds <= ${bizdate}
                            AND     is_delete = 'N'
                            AND     store_code IS NOT NULL
                            AND     store_name IS NOT NULL 
            ) t9
            ON 
            t9.dish_type_children_name = t8.dish_type_children_name --种类
            AND 
            t9.ds = t8.ds --日期
            AND t9.store_name = t8.shop_name --店名
            ) t10
LEFT JOIN   (
                SELECT  dish_connect_stan_id
                        ,SUM(quantity) AS quantity
                        --,COUNT(DISTINCT pos_id) AS order_amount --^
                        ,ds AS sale_date
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY dish_connect_stan_id
                         ,ds
            ) t11
ON      t11.dish_connect_stan_id = t10.mdm_dish_id
AND     t11.sale_date = t10.ds
WHERE   dish_connect_stan_id IS NOT NULL
AND     is_sale = 'Y'
) a --^
LEFT JOIN (
                SELECT  --dish_connect_stan_id      --一个菜品一天的销量
                        --,SUM(quantity) AS quantity
                        store_name
                        ,COUNT(DISTINCT pos_id) AS order_amount
                        ,ds AS b_ds
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY store_name
                         ,ds
) b
ON b.store_name = a.store_name
AND 
a.ds = b.b_ds --^
GROUP BY 
a.dish_name
,a.dish_type_children_name
,a.store_name 
--替换结束
) t12
) t14
ON 
t13.dish_type_children_name=t14.dish_type_children_name
AND 
t13.shop_name = t14.store_name 
GROUP BY 
t13.dish_code
,t13.dish_name
,t13.dish_type_children_code
,t13.dish_type_children_name
) t16
LEFT JOIN 
(
------------------------------------------------------------------菜、类，same_dish计算平均点击率,出列表2   --√有问题
SELECT 
t15.dish_code
,t15.dish_name
,t15.dish_type_children_code
,t15.dish_type_children_name
,CONCAT_WS(',',COLLECT_SET(CONCAT(t15.same_dish,':',t15.same_dish_click_rate))) AS same_dish_click_rate
FROM 
(
SELECT 
t13.dish_code
,t13.dish_name
,t13.dish_type_children_code
,t13.dish_type_children_name
,t14.dish_name AS same_dish
,AVG(t14.click_rate1) AS same_dish_click_rate
FROM 
tmp t13
LEFT JOIN 
(
---------------------------------------------------------------该店面该品类下旧品的点击率
SELECT 
dish_type_children_name
,store_name 
,dish_name
,click_rate1
FROM 
(
--替换
SELECT 
a.dish_name
,a.dish_type_children_name
,a.store_name 
,sum(a.quantity)/SUM(b.order_amount) AS click_rate1
FROM 
(
SELECT  --^
*
FROM 
(       --^
SELECT 
t9.mdm_dish_id
,t9.dish_name
,t9.store_name 
,t9.dish_type_children_name
,t9.is_sale
,t9.ds
FROM 
(
            SELECT  mdm_dish_id
                    ,t0.dish_code
                    ,t0.dish_name
                    ,t1.store_code
                    ,t0.shop_name
                    ,t0.sx_create_time
                    ,t0.sx_effect_time
                    ,t1.dish_unicode
                    ,t1.dish_type_children_code
                    ,t1.dish_type_children_name
                    ,t1.is_sale
                    ,t1.ds
            FROM    (
                        SELECT  dish_code
                                ,dish_name --,class2_code
                                --,class2_name
                                ,shop_code
                                ,shop_name
                                ,sx_create_time
                                ,sx_effect_time
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上市表
                        WHERE   ds = ${bizdate}
                        AND     sx_status = 6
                        AND     market_foreign = 0 
                    ) t0
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,dish_code --,dish_name
                                    ,store_code
                                    ,store_name
                                    ,dish_unicode
                                    ,dish_type_children_code
                                    ,dish_type_children_name
                                    ,is_sale
                                    ,is_delete
                                    ,ds
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds <= ${bizdate}
                            AND     is_delete = 'N'
                            AND     store_code IS NOT NULL
                            AND     store_name IS NOT NULL 
                        ) t1
            ON      t0.dish_code = t1.dish_code
            AND     t0.shop_name = t1.store_name
            AND      t1.ds >= TO_CHAR(t0.sx_effect_time,'yyyymmdd')
            AND     t1.ds <= TO_CHAR(DATEADD(t0.sx_effect_time,6,'dd'),'yyyymmdd')
            WHERE   t1.is_delete IS NOT NULL --新品维度表
            ) t8
            LEFT JOIN 
            -----------菜品维度表相同dish_type_children_name、ds的旧品、store_name
            (
                                    SELECT  mdm_dish_id
                                    ,dish_code
                                    ,dish_name
                                    ,store_code
                                    ,store_name
                                    ,dish_unicode
                                    ,dish_type_children_code
                                    ,dish_type_children_name
                                    ,is_sale
                                    ,is_delete
                                    ,ds
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds <= ${bizdate}
                            AND     is_delete = 'N'
                            AND     store_code IS NOT NULL
                            AND     store_name IS NOT NULL 
            ) t9
            ON 
            t9.dish_type_children_name = t8.dish_type_children_name
            AND 
            t9.ds = t8.ds 
            AND t9.store_name = t8.shop_name
            ) t10
LEFT JOIN   (
                SELECT  dish_connect_stan_id
                        ,SUM(quantity) AS quantity
                        --,COUNT(DISTINCT pos_id) AS order_amount --^
                        ,ds AS sale_date
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY dish_connect_stan_id
                         ,ds
            ) t11
ON      t11.dish_connect_stan_id = t10.mdm_dish_id
AND     t11.sale_date = t10.ds
WHERE   dish_connect_stan_id IS NOT NULL
AND     is_sale = 'Y'
) a --^
LEFT JOIN (
                SELECT  --dish_connect_stan_id      --一个菜品一天的销量
                        --,SUM(quantity) AS quantity
                        store_name
                        ,COUNT(DISTINCT pos_id) AS order_amount
                        ,ds AS b_ds
                FROM    edw_prd.dwd_trd_order_di --下单表
                WHERE   ds <= ${bizdate}
                GROUP BY store_name
                         ,ds
) b
ON b.store_name = a.store_name
AND 
a.ds = b.b_ds --^
GROUP BY 
a.dish_name
,a.dish_type_children_name
,a.store_name 
--替换结束
) t12
) t14
ON 
t13.dish_type_children_name=t14.dish_type_children_name
AND 
t13.shop_name = t14.store_name 
GROUP BY 
t13.dish_code
,t13.dish_name
,t13.dish_type_children_code
,t13.dish_type_children_name
,t14.dish_name --?
) t15
GROUP BY 
t15.dish_code
,t15.dish_name
,t15.dish_type_children_code
,t15.dish_type_children_name
) t17
ON 
t16.dish_name = t17.dish_name
AND 
t16.dish_type_children_name = t17.dish_type_children_name 
ORDER BY t16.dish_type_children_name , sx_after_1week_click_rate DESC    
;




















--------------------------------------------------------测试:列表2
--WITH tmp AS (
--SELECT 
--dish_code
--,dish_name
--,dish_type_children_code
--,dish_type_children_name
--,shop_name
--,SUM(quantity)/SUM(order_amount) AS sx_after_1week_click_rate
--FROM 
--(
--SELECT--^
--*
--FROM 
--( --^
--SELECT  *
--        ,ROW_NUMBER() OVER (PARTITION BY mdm_dish_id,sx_effect_time ORDER BY sale_date ) AS sx_after_day
--FROM    (
--            SELECT  mdm_dish_id
--                    ,t0.dish_code
--                    ,t0.dish_name
--                    ,t1.store_code
--                    ,t0.shop_name
--                    ,t0.sx_create_time
--                    ,t0.sx_effect_time
--                    ,t1.dish_unicode
--                    ,t1.dish_type_children_code
--                    ,t1.dish_type_children_name
--                    ,t1.is_sale
--                    ,t1.ds
--                    --,ROW_NUMBER() OVER (PARTITION BY t0.dish_code,t0.shop_code,t1.dish_unicode ORDER BY t1.ds ) AS rk
--            FROM    (
--                        SELECT  dish_code
--                                ,dish_name 
--                                ,shop_code
--                                ,shop_name
--                                ,sx_create_time
--                                ,sx_effect_time
--                        FROM    alg_prd.dws_new_dish_shelve_df --新品上市表
--                        WHERE   ds = ${bizdate}
--                        AND     sx_status = 6
--                        AND     market_foreign = 0 
--                    ) t0
--            LEFT JOIN   (
--                            SELECT  mdm_dish_id
--                                    ,dish_code 
--                                    ,store_code
--                                    ,store_name
--                                    ,dish_unicode
--                                    ,dish_type_children_code
--                                    ,dish_type_children_name
--                                    ,is_sale
--                                    ,is_delete
--                                    ,ds
--                            FROM    cmdm.dim_itm_dish --菜品维表
--                            WHERE   ds <= ${bizdate}
--                            AND     is_delete = 'N'
--                            AND     store_code IS NOT NULL
--                            AND     store_name IS NOT NULL 
--                        ) t1
--            ON      t0.dish_code = t1.dish_code
--            AND     t0.shop_name = t1.store_name
--            AND     t1.ds >= TO_CHAR(t0.sx_effect_time,'yyyymmdd')
--            AND     t1.ds <= TO_CHAR(DATEADD(t0.sx_effect_time,6,'dd'),'yyyymmdd')
--            WHERE   t1.is_delete IS NOT NULL
--        ) t3 --新品维度表
--LEFT JOIN   (
--                SELECT  dish_connect_stan_id
--                        ,SUM(quantity) AS quantity
--                        --,COUNT(DISTINCT pos_id) AS order_amount  --^
--                        ,ds AS sale_date
--                FROM    edw_prd.dwd_trd_order_di --下单表
--                WHERE   ds <= ${bizdate}
--                GROUP BY dish_connect_stan_id
--                         ,ds
--            ) t4
--ON      t4.dish_connect_stan_id = t3.mdm_dish_id
--AND     t4.sale_date = t3.ds
--WHERE   dish_connect_stan_id IS NOT NULL
--AND     is_sale = 'Y' --可售
--) a --^
--LEFT JOIN (
--                SELECT  --dish_connect_stan_id      --一个菜品一天的销量
--                        --,SUM(quantity) AS quantity
--                        store_name
--                        ,COUNT(DISTINCT pos_id) AS order_amount
--                        ,ds AS b_ds
--                FROM    edw_prd.dwd_trd_order_di --下单表
--                WHERE   ds <= ${bizdate}
--                GROUP BY store_name
--                         ,ds
--) b
--ON b.store_name = a.shop_name
--AND 
--a.ds = b.b_ds ----^
--) t5 
--GROUP BY
--dish_code
--,dish_name
--,dish_type_children_code
--,dish_type_children_name
--,shop_name
--) -------------------------------------------------------------------------------------------------tmp
--------------------------------------------------------------------菜、类，same_dish计算平均点击率,出列表2   --√有问题
----SELECT 
----t15.dish_code
----,t15.dish_name
----,t15.dish_type_children_code
----,t15.dish_type_children_name
----,CONCAT_WS(',',COLLECT_SET(CONCAT(t15.same_dish,':',t15.same_dish_click_rate))) AS same_dish_click_rate
----FROM 
----(
--SELECT 
--t13.dish_code
--,t13.dish_name
--,t13.dish_type_children_code
--,t13.dish_type_children_name
--,t14.dish_name AS same_dish
--,AVG(t14.click_rate1) AS same_dish_click_rate
--FROM 
--tmp t13
--LEFT JOIN 
--(
-----------------------------------------------------------------该店面该品类下旧品的点击率
--SELECT 
--dish_type_children_name
--,store_name 
--,dish_name
--,click_rate1
--FROM 
--(
----替换
--SELECT 
--a.dish_name
--,a.dish_type_children_name
--,a.store_name 
--,sum(a.quantity)/SUM(b.order_amount) AS click_rate1
--FROM 
--(
--SELECT  --^
--*
--FROM 
--(       --^
--SELECT 
--t9.mdm_dish_id
--,t9.dish_name
--,t9.store_name 
--,t9.dish_type_children_name
--,t9.is_sale
--,t9.ds
--FROM 
--(
--            SELECT  mdm_dish_id
--                    ,t0.dish_code
--                    ,t0.dish_name
--                    ,t1.store_code
--                    ,t0.shop_name
--                    ,t0.sx_create_time
--                    ,t0.sx_effect_time
--                    ,t1.dish_unicode
--                    ,t1.dish_type_children_code
--                    ,t1.dish_type_children_name
--                    ,t1.is_sale
--                    ,t1.ds
--            FROM    (
--                        SELECT  dish_code
--                                ,dish_name --,class2_code
--                                --,class2_name
--                                ,shop_code
--                                ,shop_name
--                                ,sx_create_time
--                                ,sx_effect_time
--                        FROM    alg_prd.dws_new_dish_shelve_df --新品上市表
--                        WHERE   ds = ${bizdate}
--                        AND     sx_status = 6
--                        AND     market_foreign = 0 
--                    ) t0
--            LEFT JOIN   (
--                            SELECT  mdm_dish_id
--                                    ,dish_code --,dish_name
--                                    ,store_code
--                                    ,store_name
--                                    ,dish_unicode
--                                    ,dish_type_children_code
--                                    ,dish_type_children_name
--                                    ,is_sale
--                                    ,is_delete
--                                    ,ds
--                            FROM    cmdm.dim_itm_dish --菜品维表
--                            WHERE   ds <= ${bizdate}
--                            AND     is_delete = 'N'
--                            AND     store_code IS NOT NULL
--                            AND     store_name IS NOT NULL 
--                        ) t1
--            ON      t0.dish_code = t1.dish_code
--            AND     t0.shop_name = t1.store_name
--            AND      t1.ds >= TO_CHAR(t0.sx_effect_time,'yyyymmdd')
--            AND     t1.ds <= TO_CHAR(DATEADD(t0.sx_effect_time,6,'dd'),'yyyymmdd')
--            WHERE   t1.is_delete IS NOT NULL --新品维度表
--            ) t8
--            LEFT JOIN 
--            -----------菜品维度表相同dish_type_children_name、ds的旧品、store_name
--            (
--                                    SELECT  mdm_dish_id
--                                    ,dish_code
--                                    ,dish_name
--                                    ,store_code
--                                    ,store_name
--                                    ,dish_unicode
--                                    ,dish_type_children_code
--                                    ,dish_type_children_name
--                                    ,is_sale
--                                    ,is_delete
--                                    ,ds
--                            FROM    cmdm.dim_itm_dish --菜品维表
--                            WHERE   ds <= ${bizdate}
--                            AND     is_delete = 'N'
--                            AND     store_code IS NOT NULL
--                            AND     store_name IS NOT NULL 
--            ) t9
--            ON 
--            t9.dish_type_children_name = t8.dish_type_children_name
--            AND 
--            t9.ds = t8.ds 
--            AND t9.store_name = t8.shop_name
--            ) t10
--LEFT JOIN   (
--                SELECT  dish_connect_stan_id
--                        ,SUM(quantity) AS quantity
--                        --,COUNT(DISTINCT pos_id) AS order_amount --^
--                        ,ds AS sale_date
--                FROM    edw_prd.dwd_trd_order_di --下单表
--                WHERE   ds <= ${bizdate}
--                GROUP BY dish_connect_stan_id
--                         ,ds
--            ) t11
--ON      t11.dish_connect_stan_id = t10.mdm_dish_id
--AND     t11.sale_date = t10.ds
--WHERE   dish_connect_stan_id IS NOT NULL
--AND     is_sale = 'Y'
--) a --^
--LEFT JOIN (
--                SELECT  --dish_connect_stan_id      --一个菜品一天的销量
--                        --,SUM(quantity) AS quantity
--                        store_name
--                        ,COUNT(DISTINCT pos_id) AS order_amount
--                        ,ds AS b_ds
--                FROM    edw_prd.dwd_trd_order_di --下单表
--                WHERE   ds <= ${bizdate}
--                GROUP BY store_name
--                         ,ds
--) b
--ON b.store_name = a.store_name
--AND 
--a.ds = b.b_ds --^
--GROUP BY 
--a.dish_name
--,a.dish_type_children_name
--,a.store_name 
----替换结束
--) t12
--) t14
--ON 
--t13.dish_type_children_name=t14.dish_type_children_name
--AND 
--t13.shop_name = t14.store_name 
--GROUP BY 
--t13.dish_code
--,t13.dish_name
--,t13.dish_type_children_code
--,t13.dish_type_children_name
--,t14.dish_name
--) t15
--GROUP BY 
--t15.dish_code
--,t15.dish_name
--,t15.dish_type_children_code
--,t15.dish_type_children_name;

