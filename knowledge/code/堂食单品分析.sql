drop table if exists uat.tangshi_single_linshi_0413;
CREATE TABLE IF NOT EXISTS uat.tangshi_single_linshi_0413  lifecycle 7 as 
WITH online_model_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20251201'
      AND forecast_date = REPLACE(CAST(DATE_SUB(TO_DATE(ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
),
actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds,
            dish_name,
            dish_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
            ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE  ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds
),
table1 AS (
    SELECT
        a.ds AS adb_time,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity AS rel_qty,
        NVL(b.forecast_qty, 0) AS for_qty
    FROM actual_sales_data a
    LEFT JOIN online_model_forecast b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.forecast_date
    WHERE a.ds >= '20260101'  and b.forecast_qty is not NULL 
)
SELECT * from table1;
--

SELECT
    adb_time,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`
    ,COUNT(1) as cnt
FROM uat.tangshi_single_linshi_0413
WHERE 
rel_qty > 0  
-- and dish_code in (select dish_code from uat.tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D') )
and dish_unicode in ( SELECT
        dish_unicode
    FROM argo_2.src_oss_forecast_end
    WHERE ds > '${bizdate_5}' GROUP BY dish_unicode)
GROUP BY adb_time
ORDER BY adb_time;
--
WITH dish_sales AS (
    SELECT 
        dish_code,
        SUM(rel_qty) AS sum_rel_qty
    FROM uat.tangshi_single_linshi_0413
    WHERE store_code IS NOT NULL and rel_qty>0 
    GROUP BY dish_code
),
ordered_sales AS (
    SELECT 
        dish_code,
        sum_rel_qty,
        SUM(sum_rel_qty) OVER (ORDER BY sum_rel_qty DESC) AS cum_sales,
        SUM(sum_rel_qty) OVER () AS total_sales
    FROM dish_sales
)
SELECT 
    dish_code,
    sum_rel_qty
FROM ordered_sales
WHERE cum_sales / total_sales <= 0.8
ORDER BY sum_rel_qty DESC;
---
SELECT dish_code,AVG(rel_qty) as rel_qty from uat.tangshi_single_linshi_0413
where store_code is not NULL GROUP BY dish_code ;
---

SELECT
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`,
        -- 正向偏差：预测偏高，for_qty > rel_qty
    SUM(IF(for_qty > rel_qty, for_qty - rel_qty, 0)) / SUM(rel_qty) AS `正向偏差`,

    -- 负向偏差：预测偏低，for_qty < rel_qty
    SUM(IF(for_qty < rel_qty, rel_qty - for_qty, 0)) / SUM(rel_qty) AS `负向偏差`
FROM uat.tangshi_single_linshi_0413 a 
-- WHERE rel_qty > 0  and dish_code in (select dish_code from uat.tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D') )
WHERE rel_qty > 0  and dish_code IN (
        '12010001','12020050','01010106','14010105','12010006','12020042',
        '90000258','70002045','09010232','03010027','10030307','90008439',
        '11010292','03010143','11010262','03010013','01060061','09060100',
        '90009875','90000100','90007523','10010156','01060115','70000950',
        '90002005','09040051','14010035','90002079','70000277','90000933',
        '10020071','11010428','11010252','70001779','03010025','70002898',
        '09030119','10020041','90000578','10020069','90005189','09020305',
        '03010019','09030481','10010049','70001206','09060089','10010025',
        '90000514','90001027','10020051','01060062','01060064','10020021',
        '90003816','90002159','70000810','10020025','90000412','70001476',
        '10010017','90001516','09040063','90004294','09040197','11010086',
        '10020073'
      )
and store_code='115126'
;

---

SELECT dish_unicode
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     dish_unicode IS NOT NULL;
---- 

SELECT DISTINCT
       dish_type_parent_code
      ,dish_type_parent_name
      ,dish_type_children_code
      ,dish_type_children_name
      ,dish_code
      ,dish_name
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     dish_unicode IS NOT NULL
    and dish_code IN (
        '12010001','12020050','01010106','14010105','12010006','12020042',
        '90000258','70002045','09010232','03010027','10030307','90008439',
        '11010292','03010143','11010262','03010013','01060061','09060100',
        '90009875','90000100','90007523','10010156','01060115','70000950',
        '90002005','09040051','14010035','90002079','70000277','90000933',
        '10020071','11010428','11010252','70001779','03010025','70002898',
        '09030119','10020041','90000578','10020069','90005189','09020305',
        '03010019','09030481','10010049','70001206','09060089','10010025',
        '90000514','90001027','10020051','01060062','01060064','10020021',
        '90003816','90002159','70000810','10020025','90000412','70001476',
        '10010017','90001516','09040063','90004294','09040197','11010086',
        '10020073'
      );
---
SELECT
    b.abc_band,COUNT(1),avg(rel_qty) as avg_qty,max(rel_qty) as ma1,min(rel_qty) as m1,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`,
        -- 正向偏差：预测偏高，for_qty > rel_qty
    SUM(IF(for_qty > rel_qty, for_qty - rel_qty, 0)) / SUM(rel_qty) AS `正向偏差`,

    -- 负向偏差：预测偏低，for_qty < rel_qty
    SUM(IF(for_qty < rel_qty, rel_qty - for_qty, 0)) / SUM(rel_qty) AS `负向偏差`
FROM uat.tangshi_single_linshi_0413 a 
left join (select dish_code,abc_band from uat.tangshi_single_linshi_0413_abc) b 
on a.dish_code = b.dish_code 
WHERE rel_qty > 0  and store_code='115126'
GROUP BY b.abc_band
;
--
SELECT
    COUNT(1),avg(rel_qty) as avg_qty,max(rel_qty) as ma1,min(rel_qty) as m1,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`,
        -- 正向偏差：预测偏高，for_qty > rel_qty
    SUM(IF(for_qty > rel_qty, for_qty - rel_qty, 0)) / SUM(rel_qty) AS `正向偏差`,

    -- 负向偏差：预测偏低，for_qty < rel_qty
    SUM(IF(for_qty < rel_qty, rel_qty - for_qty, 0)) / SUM(rel_qty) AS `负向偏差`
FROM uat.tangshi_single_linshi_0413 a 
left join (select dish_code,abc_band from uat.tangshi_single_linshi_0413_abc) b 
on a.dish_code = b.dish_code 
WHERE rel_qty > 0  and store_code='115126'
GROUP BY b.abc_band
;
---
SELECT
    a.dish_code
FROM uat.tangshi_single_linshi_0413 a 
left join (select dish_code,abc_band from uat.tangshi_single_linshi_0413_abc) b 
on a.dish_code = b.dish_code 
WHERE rel_qty > 0  and b.dish_code is NULL 
GROUP BY a.dish_code
;


---
SELECT
    COUNT(1),avg(rel_qty) as avg_qty,max(rel_qty) as ma1,min(rel_qty) as m1,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`,
        -- 正向偏差：预测偏高，for_qty > rel_qty
    SUM(IF(for_qty > rel_qty, for_qty - rel_qty, 0)) / SUM(rel_qty) AS `正向偏差`,

    -- 负向偏差：预测偏低，for_qty < rel_qty
    SUM(IF(for_qty < rel_qty, rel_qty - for_qty, 0)) / SUM(rel_qty) AS `负向偏差`
FROM uat.tangshi_single_linshi_0413 a 
left join (select dish_code,abc_band from uat.tangshi_single_linshi_0413_abc) b 
on a.dish_code = b.dish_code 
WHERE rel_qty > 0  
;
---

SELECT
    adb_time,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`
FROM uat.tangshi_single_linshi_0413
WHERE rel_qty > 0  and dish_code in (select dish_code from uat.tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D') )
GROUP BY adb_time
ORDER BY adb_time;
--- 

--
SELECT
    adb_time,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`,
        sum(if(for_qty - rel_qty > 5 and (for_qty - rel_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "正向badcase率",


    sum(if(rel_qty - for_qty > 5 and (rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "逆向badcase率",


    sum(if(abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合badcase率"
FROM uat.tangshi_single_linshi_0413 
WHERE rel_qty > 0 and adb_time>=20260101 and dish_code in (select dish_code from uat.tangshi_single_linshi_0413_abc where abc_band in ('A','B','C') )
GROUP BY adb_time;

---
select  * from uat.tangshi_single_linshi_0413_abc;


---
SELECT
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`
FROM uat.tangshi_single_linshi_0413
WHERE rel_qty > 0  and dish_code in (SELECT 
        dish_code
FROM cmdm.dim_itm_dish
WHERE dish_type IN ('1', '2')
    AND is_delete = 'N'
    AND is_sale = 'Y'
    AND ds = MAX_PT('cmdm.dim_itm_dish')
    and dish_type_children_name='蔬菜类' GROUP BY dish_code);


    
---
drop table uat.tangshi_single_linshi_0413_abc;
create table uat.tangshi_single_linshi_0413_abc lifecycle 3 as 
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
    SUM(pay_money_30d) AS pay_money_30d
  FROM base
  where pay_money_30d>0
  GROUP BY
    --shop_name,
    dish_code
)
,
ordered AS (
  SELECT
    dish_code,
    pay_money_30d,
    SUM(pay_money_30d) OVER () AS total_pay_money,
    SUM(pay_money_30d) OVER (
      ORDER BY pay_money_30d DESC, dish_code
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_pay_money
  FROM base1
  WHERE pay_money_30d > 0
)
--INSERT INTO argo_2_dev.ads_argo_dish_ABC_new PARTITION (ws='${bizdate}')
SELECT
  --shop_name,
  dish_code,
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

---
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
;


---
SELECT replace(substr(verifi_time,1,7),'-',''),
        sum(verify_reduce_money)/(SUM(discount_price) + SUM(verify_reduce_money)) as discount_value
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
and is_hx = 'Y' and replace(substr(verifi_time,1,10),'-','')>=20260201
GROUP BY replace(substr(verifi_time,1,7),'-','');
---

SELECT * from argo_2.src_feishu_argo_mid_store_df 
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag='是' and store_name like "%%";


---
select store_name
   FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and province_name like "%广东%"
                and store_status_name='营业';



---
SELECT  *
FROM    edw_prd.dws_mbr_pos_bill_di
WHERE   ds = 20260412   LIMIT 100
;
---

---- 
SELECT  sum(account_money) / sum(bill_origin_money)
FROM    edw_prd.dws_mbr_pos_bill_di
WHERE   ds >=20251101
;
--
SELECT
    CASE
        WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
        WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
    END AS stat_month,
    SUM(account_money) / SUM(bill_origin_money) AS rate
FROM edw_prd.dws_mbr_pos_bill_di
WHERE
    (ds BETWEEN 20251101 AND 20260131
     OR ds BETWEEN 20260301 AND 20260331)
GROUP BY
    CASE
        WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
        WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
    END
ORDER BY stat_month;

--- 试点门店 
SELECT  CASE    WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
                WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
        END AS stat_month
        ,1 - (SUM(account_money) / SUM(bill_origin_money)) AS rate
FROM    edw_prd.dws_mbr_pos_bill_di
WHERE   (
            ds BETWEEN 20251101 AND 20260131
            OR      ds BETWEEN 20260301 AND 20260331
)
AND     store_name IN ('深圳十九店','深圳十五店','深圳三十六店','深圳三十八店','深圳五店','深圳二十六店','深圳六十二店','深圳二十三店','深圳五十七店','深圳二十八店','深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店','深圳三店','深圳新十三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店')
GROUP BY CASE   WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
        WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
END
ORDER BY stat_month
;

--- 非试点店
--- 试点门店 
SELECT  CASE    WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
                WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
        END AS stat_month
        ,1 - (SUM(account_money) / SUM(bill_origin_money)) AS rate
FROM    edw_prd.dws_mbr_pos_bill_di
WHERE   (
            ds BETWEEN 20251101 AND 20260131
            OR      ds BETWEEN 20260301 AND 20260331
)
AND     store_name NOT IN ('深圳十九店','深圳十五店','深圳三十六店','深圳三十八店','深圳五店','深圳二十六店','深圳六十二店','深圳二十三店','深圳五十七店','深圳二十八店','深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店','深圳三店','深圳新十三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店')
AND     store_name IN (
            SELECT  store_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND     province_name LIKE "%广东%"
            and manager_region_name ='张小军'
            AND     store_status_name = '营业'
        ) 
GROUP BY CASE   WHEN ds BETWEEN 20251101 AND 20260131 THEN '202511-202601'
        WHEN ds BETWEEN 20260301 AND 20260331 THEN '202603'
END
ORDER BY stat_month
;

--  试点店
SELECT  stat_month
        ,AVG(store_rate) AS avg_rate
FROM    (
            SELECT  store_name
                    ,CASE    WHEN ds BETWEEN '20251101' AND '20260131' THEN '202511-202601'
                             WHEN ds BETWEEN '20260301' AND '20260331' THEN '202603'
                     END AS stat_month
                    ,1 - (SUM(account_money) / SUM(bill_origin_money)) AS store_rate
            FROM    edw_prd.dws_mbr_pos_bill_di
            WHERE   (
                        ds BETWEEN '20251101' AND '20260131'
                        OR ds BETWEEN '20260301' AND '20260331'
                    )
            AND     store_name IN (
                        '深圳十九店','深圳十五店','深圳三十六店','深圳三十八店','深圳五店',
                        '深圳二十六店','深圳六十二店','深圳二十三店','深圳五十七店','深圳二十八店',
                        '深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店',
                        '深圳三店','深圳新十三店','深圳三十七店','深圳十七店','深圳三十三店',
                        '深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店',
                        '深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店',
                        '深圳十二店','深圳六十九店','深圳三十二店'
                    )
            GROUP BY
                    store_name
                    ,CASE    WHEN ds BETWEEN '20251101' AND '20260131' THEN '202511-202601'
                             WHEN ds BETWEEN '20260301' AND '20260331' THEN '202603'
                     END
        ) t
GROUP BY stat_month
ORDER BY stat_month
;


--  非试点店
SELECT  stat_month
        ,AVG(store_rate) AS avg_rate
FROM    (
            SELECT  store_name
                    ,CASE    WHEN ds BETWEEN '20251101' AND '20260131' THEN '202511-202601'
                             WHEN ds BETWEEN '20260301' AND '20260331' THEN '202603'
                     END AS stat_month
                    ,1 - (SUM(account_money) / SUM(bill_origin_money)) AS store_rate
            FROM    edw_prd.dws_mbr_pos_bill_di
            WHERE   (
                        ds BETWEEN '20251101' AND '20260131'
                        OR ds BETWEEN '20260301' AND '20260331'
                    )
            AND     store_name NOT IN (
                        '深圳十九店','深圳十五店','深圳三十六店','深圳三十八店','深圳五店',
                        '深圳二十六店','深圳六十二店','深圳二十三店','深圳五十七店','深圳二十八店',
                        '深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店',
                        '深圳三店','深圳新十三店','深圳三十七店','深圳十七店','深圳三十三店',
                        '深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店',
                        '深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店',
                        '深圳十二店','深圳六十九店','深圳三十二店'
                    )
            AND     store_name IN (
                        SELECT  store_name
                        FROM    cmdm.dim_pub_store_basic
                        WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                        AND     province_name LIKE '%广东%'
                        AND     manager_region_name = '张小军'
                        AND     store_status_name = '营业'
                    )
            GROUP BY
                    store_name
                    ,CASE    WHEN ds BETWEEN '20251101' AND '20260131' THEN '202511-202601'
                             WHEN ds BETWEEN '20260301' AND '20260331' THEN '202603'
                     END
        ) t
GROUP BY stat_month
ORDER BY stat_month
;

--
select * from alg_prd_dev.ads_algo_material_avg_dailysales_fix_df
where ds=20260426 and avg_hight_dailysales is not NULL;

--
select * from alg_prd.ads_algo_material_avg_dailysales_fix_df
where ds=20260426 and avg_hight_dailysales is not NULL;




---
SELECT abc_band,COUNT(1) from  uat.tangshi_single_linshi_0413_abc
GROUP BY abc_band;