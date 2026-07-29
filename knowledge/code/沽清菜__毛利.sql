--odps sql 
--********************************************************************--
--创建时间:2026-04-09 16:18:12
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select store_name,dish_code,dish_name,dish_type_parent_name,avg(profit) as profit from (
select store_name,dish_code,dish_name,dish_type_parent_name, (actual_sale_price_ti - actual_cost_price) as profit
from 
uds.ads_itm_dish_rate_detail_di
where ds >= 20260325
and actual_gross_profit_rate is not null
and actual_dish_cost <> 0
and dish_type_parent_name <> '外卖'
and actual_sale_price_ti/actual_cost_price < 10
)
where profit < 240 
group by store_name,dish_code,dish_name,dish_type_parent_name

;


WITH 

profit as (
    select store_name,dish_code,dish_name,dish_type_parent_name,standard_name,avg(profit) as profit from (
select store_name,dish_code,dish_name,dish_type_parent_name,standard_name, (actual_sale_price_ti - actual_cost_price) as profit
from 
uds.ads_itm_dish_rate_detail_di
where ds >= 20260310
and actual_gross_profit_rate is not null
and actual_dish_cost <> 0
and dish_type_parent_name <> '外卖'
and actual_sale_price_ti/actual_cost_price < 10
)
where profit < 240 
and profit > 0
group by store_name,dish_code,dish_name,dish_type_parent_name,standard_name

)

    SELECT
      shop_name,
      dish_code,
      dish_name,
      standard_name,
      pay_quantity,
      pay_money,
      REPLACE(SUBSTR(busi_date, 1, 10), '-', '') AS busi_date
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >= '${today-30}'
      AND dish_name NOT LIKE '%自选料台%'
      and pay_money>0



;
,base AS (
  SELECT
    shop_name,
    dish_code,
    dish_name,
    SUM(pay_money) AS pay_money_30d
  FROM (
    SELECT
      shop_name,
      dish_code,
      dish_name,
      pay_money,
      REPLACE(SUBSTR(busi_date, 1, 10), '-', '') AS busi_date
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >= '${today-30}'
      AND dish_name NOT LIKE '%自选料台%'
  ) t
  GROUP BY
    shop_name,
    dish_code,
    dish_name
),

ordered AS (
  SELECT
    shop_name,
    dish_code,
    dish_name,
    pay_money_30d,
    SUM(pay_money_30d) OVER (PARTITION BY shop_name) AS total_pay_money,
    SUM(pay_money_30d) OVER (
      PARTITION BY shop_name
      ORDER BY pay_money_30d DESC, dish_code, dish_name
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_pay_money
  FROM base
)
INSERT INTO argo_2_dev.ads_argo_dish_ABC_new PARTITION (ws='${bizdate}')
SELECT
  shop_name,
  dish_code,
  dish_name,
  pay_money_30d,
  total_pay_money,
  cum_pay_money,
  cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) AS cum_pct,
  CASE
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.25 THEN 'A'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.5 THEN 'B'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.75 THEN 'C'
    ELSE 'D'
  END AS abc_band
FROM ordered;






WITH profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        dish_type_parent_name,
        standard_name,
        actual_cost_price AS profit
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds >= 20260310
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
    --   AND dish_type_parent_name <> '外卖'
    --   AND actual_sale_price_ti / actual_cost_price < 10
),

profit_std AS (
    -- 门店 + 菜品 + 规格 的整份成本
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品 的整份成本兜底
    SELECT
        store_name,
        dish_code,
        dish_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name
),

sale AS (
    SELECT
        shop_name,
        dish_code,
        dish_name,
        standard_name,
        pay_quantity,
        pay_money,
        REPLACE(SUBSTR(busi_date, 1, 10), '-', '') AS busi_date
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >= '${today-30}'
      AND dish_name NOT LIKE '%自选料台%'
      AND pay_money > 0
      AND dish_parent_class <> '套餐'
)
,base as (
SELECT
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date,
    SUM(s.pay_quantity) AS pay_quantity,
    SUM(s.pay_money) AS pay_money,

    -- 命中规格取整份成本；规格未命中则按门店菜品取半份成本
    AVG(
        CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE NULL
        END
    ) AS unit_cost,

    SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS total_cost,

    SUM(s.pay_money) - SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS pay_money_30d

FROM sale s
LEFT JOIN profit_std ps
    ON s.shop_name = ps.store_name
   AND s.dish_code = ps.dish_code
   AND s.standard_name = ps.standard_name
LEFT JOIN profit_dish pd
    ON s.shop_name = pd.store_name
   AND s.dish_code = pd.dish_code
GROUP BY
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date
)
,base1 as (
      SELECT
    --shop_name,
    dish_code,
    dish_name,
    SUM(pay_money_30d) AS pay_money_30d
  FROM base
  where pay_money_30d>0
  GROUP BY
    --shop_name,
    dish_code,
    dish_name
)
,
ordered AS (
  SELECT
    dish_code,
    dish_name,
    pay_money_30d,
    SUM(pay_money_30d) OVER () AS total_pay_money,
    SUM(pay_money_30d) OVER (
      ORDER BY pay_money_30d DESC, dish_code, dish_name
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_pay_money
  FROM base1
  WHERE pay_money_30d > 0
)
--INSERT INTO argo_2_dev.ads_argo_dish_ABC_new PARTITION (ws='${bizdate}')
select abc_band,COUNT(1) from (
SELECT
  --shop_name,
  dish_code,
  dish_name,
  pay_money_30d,
  total_pay_money,
  cum_pay_money,
  cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) AS cum_pct,
  CASE
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.25 THEN 'A'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.5 THEN 'B'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.75 THEN 'C'
    ELSE 'D'
  END AS abc_band
FROM ordered
)
GROUP BY abc_band
;

select abc_band,COUNT(1)
from argo_2_dev.ads_argo_dish_ABC_new
where ws = MAX_PT('argo_2_dev.ads_argo_dish_abc_new')
GROUP BY abc_band;




select * from udi.ods_pos_rep_dish_sale_shop_df
where ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df');