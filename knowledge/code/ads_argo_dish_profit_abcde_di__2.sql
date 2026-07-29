--odps sql 
--********************************************************************--
--创建时间:2026-04-24 15:23:34
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

-- ********************************************************************--
-- author:张敏-宋振组
-- create time:2026-04-24 14:48:07
-- ********************************************************************--
WITH profit_base AS 
(
    SELECT  store_name
            ,dish_code
            ,dish_name
            ,dish_type_parent_name
            ,standard_name
            ,actual_cost_price AS profit
    FROM    uds.ads_itm_dish_rate_detail_di --昨天的分区下午一点输出
    WHERE   ds BETWEEN '${bizdate-29}' AND '${bizdate}'
    AND     actual_gross_profit_rate IS NOT NULL
    AND     actual_dish_cost <> 0
)
,profit_std AS 
(
    -- 门店 + 菜品 + 规格 的整份成本
    SELECT  store_name
            ,dish_code
            ,dish_name
            ,standard_name
            ,AVG(profit) AS profit
    FROM    profit_base
    WHERE   profit < 240 --人工卡的，大余240可能有误
    AND     profit > 0
    GROUP BY store_name
             ,dish_code
             ,dish_name
             ,standard_name
)
,profit_dish AS 
(
    -- 门店 + 菜品 的整份成本兜底
    SELECT  store_name
            ,dish_code
            ,dish_name
            ,AVG(profit) AS profit
    FROM    profit_base
    WHERE   profit < 240
    AND     profit > 0
    GROUP BY store_name
             ,dish_code
             ,dish_name
)
,sale AS 
(
    SELECT  shop_name
            ,dish_code
            ,dish_unicode
            ,dish_name
            ,standard_name
            ,pay_quantity
            ,pay_money
            ,REPLACE(SUBSTR(busi_date,1,10),'-','') AS busi_date
    FROM    udi.ods_pos_rep_dish_sale_shop_df
    WHERE   ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
    AND     REPLACE(SUBSTR(busi_date,1,10),'-','') >= '${bizdate-29}'
    AND     dish_name NOT LIKE '%自选料台%'
    AND     pay_money > 0
    AND     dish_parent_class <> '套餐'
)
,base AS 
(
    SELECT  s.shop_name
            ,s.dish_code
            ,s.dish_unicode
            ,s.dish_name
            ,s.standard_name
            ,s.busi_date
            ,SUM(s.pay_quantity) AS pay_quantity
            ,SUM(s.pay_money) AS pay_money -- 命中规格取整份成本；规格未命中则按门店菜品取半份成本
            ,AVG(
                CASE    WHEN ps.profit IS NOT NULL THEN ps.profit
                        WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
                        ELSE NULL
                END
            ) AS unit_cost
            ,SUM(s.pay_quantity * CASE    WHEN ps.profit IS NOT NULL THEN ps.profit
                    WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
                    ELSE 0
            END) AS total_cost
            ,SUM(s.pay_money) - SUM(s.pay_quantity * CASE    WHEN ps.profit IS NOT NULL THEN ps.profit
                    WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
                    ELSE 0
            END) AS pay_money_30d
    FROM    sale s
    LEFT JOIN profit_std ps
    ON      s.shop_name = ps.store_name
    AND     s.dish_code = ps.dish_code
    AND     s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
    ON      s.shop_name = pd.store_name
    AND     s.dish_code = pd.dish_code
    GROUP BY s.shop_name
             ,s.dish_code
             ,s.dish_unicode
             ,s.dish_name
             ,s.standard_name
             ,s.busi_date
)
,base1 AS 
(
    SELECT  dish_code
            , dish_unicode
            ,max(dish_name) AS dish_name
            ,SUM(pay_money_30d) AS pay_money_30d
    FROM    base
    WHERE   pay_money_30d > 0
    GROUP BY dish_code,dish_unicode
)
,ordered AS 
(
    SELECT  dish_code
            ,dish_unicode
            ,dish_name
            ,pay_money_30d
            ,SUM(pay_money_30d) OVER () AS total_pay_money
            ,SUM(pay_money_30d) OVER (ORDER BY pay_money_30d DESC,dish_code,dish_unicode,dish_name ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW ) AS cum_pay_money
    FROM    base1
    WHERE   pay_money_30d > 0
)
INSERT OVERWRITE TABLE argo_2.ads_argo_dish_profit_abcde_di PARTITION (ds = '${bizdate}')
SELECT  --shop_name,
        dish_code
        ,dish_unicode
        ,dish_name
        ,pay_money_30d
        ,total_pay_money
        ,cum_pay_money
        ,cum_pay_money * 1.0 / NULLIF(total_pay_money,0) AS cum_pct
        ,CASE   WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money,0) <= 0.2 THEN 'A'
                WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money,0) <= 0.4 THEN 'B'
                WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money,0) <= 0.6 THEN 'C'
                WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money,0) <= 0.8 THEN 'D'
                ELSE 'E'
        END AS abc_band
FROM    ordered

