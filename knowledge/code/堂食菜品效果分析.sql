WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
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
    GROUP BY a.store_code, a.dish_unicode, a.ds
),
forecast_data AS (
    SELECT
        store_code,
        dish_unicode,
        model_pred AS for_qty,
        target_ds
    FROM argo_2.src_oss_forecast_end
    WHERE ds > 0
      AND anchor_ds = ds   
      and target_ds = REPLACE(CAST(DATE_SUB(TO_DATE(anchor_ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
)
SELECT
    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0))) 
    / SUM(actual.sale_quantity) AS comprehensive_deviation,
        SUM(
        IF(
            actual.sale_quantity > 0
            AND ABS(actual.sale_quantity - forecast.for_qty) > 5
            AND ABS(actual.sale_quantity - forecast.for_qty) / actual.sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS badcase_rate,

    -- 正向偏差：预测偏高
    SUM(IF(forecast.for_qty > actual.sale_quantity, forecast.for_qty - actual.sale_quantity, 0))
        / SUM(actual.sale_quantity) AS positive_deviation,

    -- 负向偏差：预测偏低
    SUM(IF(forecast.for_qty < actual.sale_quantity, actual.sale_quantity - forecast.for_qty, 0))
        / SUM(actual.sale_quantity) AS negative_deviation,

    COUNT(1) as cnt ,actual.ds,
    SUM(actual.sale_quantity) as real_sum,
    sum(forecast.for_qty) as pre_sum
FROM actual_sales_data actual
INNER JOIN forecast_data forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   and actual.ds = forecast.target_ds
where actual.sale_quantity>0
   GROUP BY actual.ds;


---
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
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
    GROUP BY a.store_code, a.dish_unicode, a.ds
),
forecast_data AS (
    SELECT
        store_code,
        dish_unicode,
        model_pred AS for_qty,
        target_ds
    FROM argo_2.src_oss_forecast_end
    WHERE ds > 20260501
      AND anchor_ds = ds   
      and target_ds = REPLACE(CAST(DATE_SUB(TO_DATE(anchor_ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
)
SELECT
    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0))) 
    / SUM(actual.sale_quantity) AS comprehensive_deviation,
        SUM(
        IF(
            actual.sale_quantity > 0
            AND ABS(actual.sale_quantity - forecast.for_qty) > 5
            AND ABS(actual.sale_quantity - forecast.for_qty) / actual.sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS badcase_rate,

    -- 正向偏差：预测偏高
    SUM(IF(forecast.for_qty > actual.sale_quantity, forecast.for_qty - actual.sale_quantity, 0))
        / SUM(actual.sale_quantity) AS positive_deviation,

    -- 负向偏差：预测偏低
    SUM(IF(forecast.for_qty < actual.sale_quantity, actual.sale_quantity - forecast.for_qty, 0))
        / SUM(actual.sale_quantity) AS negative_deviation,

    COUNT(1) as cnt ,actual.ds
FROM actual_sales_data actual
INNER JOIN forecast_data forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   and actual.ds = forecast.target_ds
where actual.sale_quantity>0
   GROUP BY actual.ds;



---
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260510'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
            ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260510'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.ds
),

forecast_data1 AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS for_qty,
        ds,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260509' and ds=anchor_ds  and target_ds = REPLACE(CAST(DATE_SUB(TO_DATE(anchor_ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
),
forecast_data AS (
    SELECT
        m.anchor_ds,
        m.target_ds,
        m.store_code,
        m.dish_unicode,
        m.model_pred AS for_qty,
        m.ds,
        m.type
    FROM argo_2.src_oss_muti_model_forecast_end m
    WHERE m.ds >= '20260509'
      AND m.ds = m.anchor_ds
      AND m.target_ds = REPLACE(
            CAST(DATE_SUB(TO_DATE(m.anchor_ds, 'YYYYMMDD'), -2) AS STRING),
            '-',
            ''
          )
      AND EXISTS (
          SELECT 1
          FROM argo_2.src_oss_forecast_end f
          WHERE f.ds = m.ds
            AND f.anchor_ds = m.anchor_ds
            AND f.target_ds = m.target_ds
            AND f.store_code = m.store_code
            AND f.dish_unicode = m.dish_unicode
      )
)

SELECT
    forecast.type,
    actual.ds AS target_ds,

    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0)))
        / SUM(actual.sale_quantity) AS comprehensive_deviation,

    SUM(
        IF(
            actual.sale_quantity > 0
            AND ABS(actual.sale_quantity - forecast.for_qty) > 5
            AND ABS(actual.sale_quantity - forecast.for_qty) / actual.sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS badcase_rate,

    SUM(
        IF(
            forecast.for_qty > actual.sale_quantity,
            forecast.for_qty - actual.sale_quantity,
            0
        )
    ) / SUM(actual.sale_quantity) AS positive_deviation,

    SUM(
        IF(
            forecast.for_qty < actual.sale_quantity,
            actual.sale_quantity - forecast.for_qty,
            0
        )
    ) / SUM(actual.sale_quantity) AS negative_deviation,

    COUNT(1) AS cnt

FROM actual_sales_data actual
INNER JOIN forecast_data1 forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   AND actual.ds = forecast.target_ds

WHERE actual.sale_quantity > 0 and  actual.dish_unicode is not null and actual.dish_unicode!=''
GROUP BY
    forecast.type,
    actual.ds

ORDER BY
    actual.ds,
    forecast.type;

---


---  新上预测
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260510'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
            ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260510'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.ds
),

forecast_data1 AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS for_qty,
        ds,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260509' and ds=anchor_ds  and target_ds = REPLACE(CAST(DATE_SUB(TO_DATE(anchor_ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
),
forecast_data AS (
    SELECT
        m.anchor_ds,
        m.target_ds,
        m.store_code,
        m.dish_unicode,
        m.model_pred AS for_qty,
        m.ds,
        m.type
    FROM argo_2.src_oss_muti_model_forecast_end m
    WHERE m.ds >= '20260509'
      AND m.ds = m.anchor_ds
      AND m.target_ds = REPLACE(
            CAST(DATE_SUB(TO_DATE(m.anchor_ds, 'YYYYMMDD'), -2) AS STRING),
            '-',
            ''
          )
      AND EXISTS (
          SELECT 1
          FROM argo_2.src_oss_forecast_end f
          WHERE f.ds = m.ds
            AND f.anchor_ds = m.anchor_ds
            AND f.target_ds = m.target_ds
            AND f.store_code = m.store_code
            AND f.dish_unicode = m.dish_unicode
      )
)

SELECT
    actual.ds AS target_ds,

    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0)))
        / SUM(actual.sale_quantity) AS comprehensive_deviation,

    SUM(
        IF(
            actual.sale_quantity > 0
            AND ABS(actual.sale_quantity - forecast.for_qty) > 5
            AND ABS(actual.sale_quantity - forecast.for_qty) / actual.sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS badcase_rate,

    SUM(
        IF(
            forecast.for_qty > actual.sale_quantity,
            forecast.for_qty - actual.sale_quantity,
            0
        )
    ) / SUM(actual.sale_quantity) AS positive_deviation,

    SUM(
        IF(
            forecast.for_qty < actual.sale_quantity,
            actual.sale_quantity - forecast.for_qty,
            0
        )
    ) / SUM(actual.sale_quantity) AS negative_deviation,

    COUNT(1) AS cnt

FROM actual_sales_data actual
INNER JOIN forecast_data1 forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   AND actual.ds = forecast.target_ds

WHERE actual.sale_quantity > 0 and  actual.dish_unicode is not null and actual.dish_unicode!=''
GROUP BY
    actual.ds

ORDER BY
    actual.ds;




----- 桌数版本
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
    ,COUNT(1) as cnt, SUM(rel_qty)
FROM uat.tangshi_single_linshi_0413 a
WHERE 
rel_qty > 0  
-- and dish_code in (select dish_code from uat.tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D') )
and  not EXISTS  (
      SELECT 1
      FROM argo_2.src_oss_forecast_end b

      WHERE b.ds >= '20260501'
        AND b.ds = b.anchor_ds
        AND b.target_ds = REPLACE(
              CAST(DATE_SUB(TO_DATE(b.anchor_ds, 'YYYYMMDD'), -2) AS STRING),
              '-',
              ''
            )

        -- 对齐到 ds / 店 / 菜
        AND b.target_ds = a.adb_time
        AND b.store_code = a.store_code
        AND b.dish_unicode = a.dish_unicode
  )
GROUP BY adb_time
ORDER BY adb_time;



-------------    对比
-- 参数：预测跨度
-- 2 表示 T+2，1 表示 T+1，3 表示 T+3
SET forecast_gap = 2;

WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260501'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260501'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

-- 新上预测
new_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST('${forecast_gap}' AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

-- 旧：桌数拆预测
old_table_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        max(forecast_qty) AS old_for_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260501'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST('${forecast_gap}' AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY  store_code,
        dish_unicode,
        forecast_date
),

-- 统一样本：实际销量 > 0，且必须存在新上预测
base AS (
    SELECT
        a.ds AS target_ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        n.new_for_qty,
        o.old_for_qty
        ,n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    left JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
)

SELECT
    target_ds,
    -- 新上预测指标
    SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,

    SUM(
        IF(
            sale_quantity > 0
            AND ABS(sale_quantity - NVL(new_for_qty, 0)) > 5
            AND ABS(sale_quantity - NVL(new_for_qty, 0)) / sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS new_badcase_rate,

    SUM(
        IF(
            NVL(new_for_qty, 0) > sale_quantity,
            NVL(new_for_qty, 0) - sale_quantity,
            0
        )
    ) / SUM(sale_quantity) AS new_positive_deviation,

    SUM(
        IF(
            NVL(new_for_qty, 0) < sale_quantity,
            sale_quantity - NVL(new_for_qty, 0),
            0
        )
    ) / SUM(sale_quantity) AS new_negative_deviation,

    -- 旧：桌数拆指标
    SUM(ABS(sale_quantity - NVL(old_for_qty, 0))) / SUM(sale_quantity) AS old_comprehensive_deviation,

    SUM(
        IF(
            sale_quantity > 0
            AND ABS(sale_quantity - NVL(old_for_qty, 0)) > 5
            AND ABS(sale_quantity - NVL(old_for_qty, 0)) / sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS old_badcase_rate,

    SUM(
        IF(
            NVL(old_for_qty, 0) > sale_quantity,
            NVL(old_for_qty, 0) - sale_quantity,
            0
        )
    ) / SUM(sale_quantity) AS old_positive_deviation,

    SUM(
        IF(
            NVL(old_for_qty, 0) < sale_quantity,
            sale_quantity - NVL(old_for_qty, 0),
            0
        )
    ) / SUM(sale_quantity) AS old_negative_deviation,

    COUNT(1) AS cnt,
    SUM(sale_quantity) AS total_sale_quantity,
    SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

FROM base
GROUP BY target_ds
ORDER BY target_ds
;


---
SET forecast_gap = 2;

WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260501'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260501'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

new_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST('${forecast_gap}' AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

old_table_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        MAX(forecast_qty) AS old_for_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260501'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST('${forecast_gap}' AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        n.new_for_qty,
        o.old_for_qty,
        n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    LEFT JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
        target_ds,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,
        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(new_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(new_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS new_badcase_rate,

        SUM(
            IF(
                NVL(new_for_qty, 0) > sale_quantity,
                NVL(new_for_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS new_positive_deviation,

        SUM(
            IF(
                NVL(new_for_qty, 0) < sale_quantity,
                sale_quantity - NVL(new_for_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS new_negative_deviation,

        SUM(ABS(sale_quantity - NVL(old_for_qty, 0))) / SUM(sale_quantity) AS old_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        SUM(
            IF(
                NVL(old_for_qty, 0) > sale_quantity,
                NVL(old_for_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS old_positive_deviation,

        SUM(
            IF(
                NVL(old_for_qty, 0) < sale_quantity,
                sale_quantity - NVL(old_for_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS old_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        sum(old_for_qty) as old_pre_sum,
        sum(new_for_qty) as sum_for_qty,
        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

    FROM base
    GROUP BY target_ds
)

SELECT
    target_ds,

    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(new_badcase_rate, 4) AS new_badcase_rate,
    ROUND(new_positive_deviation, 4) AS new_positive_deviation,
    ROUND(new_negative_deviation, 4) AS new_negative_deviation,

    ROUND(old_comprehensive_deviation, 4) AS old_comprehensive_deviation,
    ROUND(old_badcase_rate, 4) AS old_badcase_rate,
    ROUND(old_positive_deviation, 4) AS old_positive_deviation,
    ROUND(old_negative_deviation, 4) AS old_negative_deviation,

    ROUND(old_comprehensive_deviation - new_comprehensive_deviation, 4) AS comprehensive_deviation_improve_abs,
    ROUND(old_badcase_rate - new_badcase_rate, 4) AS badcase_rate_improve_abs,

    cnt,
    total_sale_quantity,
    old_pre_sum,
    sum_for_qty,
    old_hit_cnt
FROM metrics
ORDER BY target_ds
;



---- 套餐预测偏差
drop table if exists uat.package_forecast_contrast0323;

create table if not exists uat.package_forecast_contrast0323 as
with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        nvl(c.real_qty, 0) as rel_qty,
        a.forecast_qty as for_qty,
        nvl(b.forecast_qty, 0) as for2_qty,
        nvl(d.forecast_qty, 0) as for3_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di a

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            replace(substr(adb_time, 1, 10), '-', '') as adb_time,
            forecast_qty,
            calc_log,
            version,
            ds,
            source
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
        where ds >= '20260228'
          and source = 'lgbm2'
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
       and a.ds = b.ds

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds >= '20260228'
    ) c
        on a.store_code = c.store_code
       and a.package_dish_code = c.package_dish_code
       and a.dish_unicode = c.dish_unicode
       and a.adb_time = c.adb_time

    left join (
        select
            COALESCE(b1.store_new_code,store_code) as store_code,
            package_dish_code,
            dish_unicode,
            adb_time,
            forecast_qty,
            is_available_today,
            source,
            ds
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di a
        left JOIN (SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping) b1 on a.store_code = b1.store_old_code
        where ds >= '20260228'
          and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -1) as string), '-', '')
    ) d
        on a.store_code = d.store_code
       and a.package_dish_code = d.package_dish_code
       and a.dish_unicode = d.dish_unicode
       and a.adb_time = d.adb_time
       and a.ds = d.ds

    where a.ds >= '20260228'
      and a.source = 'lgbm'
      and a.adb_time = replace(cast(date_sub(to_date(a.ds, 'yyyymmdd'), -1) as string), '-', '')
      and b.store_code is not null
)
select *
from table1
;

select
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3"
from uat.package_forecast_contrast0323
-- where adb_time>=20260323
where adb_time>=20260501
;