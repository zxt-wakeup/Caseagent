set odps.sql.select.output.showcolumntype=true;

WITH actual_sales AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds AS target_ds,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS actual_qty
    FROM (
        SELECT store_code, dish_unicode, mdm_dish_id, ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260701'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            SUM(pay_quantity) AS pay_quantity,
            SUM(free_quantity) AS free_quantity,
            SUM(gift_quantity) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260701'
        GROUP BY dish_connect_stan_id, ds
    ) b
      ON a.mdm_dish_id = b.dish_connect_stan_id
     AND a.ds = b.ds
    GROUP BY a.store_code, a.dish_unicode, a.ds
),

new_forecast AS (
    SELECT
        target_ds,
        store_code,
        dish_unicode,
        type,
        MAX(model_pred) AS new_pred
    FROM argo_2.src_oss_muti_model_forecast_v1_end
    WHERE ds >= '20260701'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -${Forecast_gap}
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY target_ds, store_code, dish_unicode, type
),

old_forecast AS (
    SELECT
        forecast_date AS target_ds,
        store_code,
        dish_unicode,
        MAX(forecast_qty) AS old_pred
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds >= '20260701'
      AND source = 'lgbm_stats'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -${Forecast_gap}
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY forecast_date, store_code, dish_unicode
),

base AS (
    SELECT
        a.target_ds,
        n.type,
        a.actual_qty,
        n.new_pred,
        o.old_pred
    FROM actual_sales a
    INNER JOIN new_forecast n
      ON a.target_ds = n.target_ds
     AND a.store_code = n.store_code
     AND a.dish_unicode = n.dish_unicode
    INNER JOIN old_forecast o
      ON a.target_ds = o.target_ds
     AND a.store_code = o.store_code
     AND a.dish_unicode = o.dish_unicode
    WHERE a.actual_qty > 0
      AND n.new_pred IS NOT NULL
      AND o.old_pred IS NOT NULL
),

metrics AS (
    SELECT
        type,
        target_ds,
        SUM(actual_qty) AS actual_sum,
        SUM(ABS(new_pred - actual_qty)) AS new_abs_error,
        SUM(ABS(old_pred - actual_qty)) AS old_abs_error,
        SUM(IF(new_pred > actual_qty, new_pred - actual_qty, 0)) AS new_over,
        SUM(IF(new_pred < actual_qty, actual_qty - new_pred, 0)) AS new_under,
        COUNT(1) AS row_cnt
    FROM base
    GROUP BY type, target_ds
)

SELECT
    type,
    target_ds,
    ROUND(100 * new_abs_error / actual_sum, 3) AS new_wmape_pct,
    ROUND(100 * old_abs_error / actual_sum, 3) AS old_wmape_pct,
    ROUND(100 * (old_abs_error - new_abs_error) / actual_sum, 3) AS improve_pp,
    ROUND(100 * new_over / actual_sum, 3) AS new_over_pct,
    ROUND(100 * new_under / actual_sum, 3) AS new_under_pct,
    ROUND(100 * (new_over - new_under) / actual_sum, 3) AS new_net_bias_pct,
    row_cnt
FROM metrics
ORDER BY target_ds DESC, type;