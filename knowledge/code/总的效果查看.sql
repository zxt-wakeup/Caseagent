set odps.sql.select.output.showcolumntype=true;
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
          AND ds >= '20260101'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260101'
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

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260101'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL  and s.source2!='dish_new_v2'  -- 新品与非新品
),

metrics AS (
    SELECT
        SUM(ABS(sale_quantity - NVL(forecast_qty, 0))) / SUM(sale_quantity) AS forecast_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS forecast_badcase_rate,

        SUM(
            IF(
                NVL(forecast_qty, 0) > sale_quantity,
                NVL(forecast_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS forecast_positive_deviation,

        SUM(
            IF(
                NVL(forecast_qty, 0) < sale_quantity,
                sale_quantity - NVL(forecast_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS forecast_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(forecast_qty) AS sum_for_qty

    FROM base
    WHERE target_ds >= '20260605' 

)

SELECT
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics;





---- 高毛利效果
set odps.sql.select.output.showcolumntype=true;
set odps.sql.select.output.showcolumntype=true;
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
                    -CAST(2 AS INT)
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
        MAX(forecast_qty) AS old_for_qty,
        source
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260501'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(2 AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,source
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
        o.source,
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
    WHERE a.sale_quantity >0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
        type,
        target_ds,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,
         SUM(ABS(sale_quantity - NVL(0.5*(new_for_qty+old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,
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
    GROUP BY target_ds,type
)
,metrics_all AS (
    SELECT
        type,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,
         SUM(ABS(sale_quantity - NVL(0.5*(new_for_qty+old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,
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
    where target_ds>=20260605
    GROUP BY type
)
SELECT
    -- target_ds,
    type,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    concat_comprehensive_deviation,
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

-- FROM metrics
-- ORDER BY target_ds,type
from metrics_all

;