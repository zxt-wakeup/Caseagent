SET odps.sql.select.output.showcolumntype = true;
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
        GROUP BY
            dish_connect_stan_id,
            ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

previous_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS previous_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

new_v1_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_v1_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_v1_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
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
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds >= '20260501'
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
      AND source = 'lgbm_stats'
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
        p.previous_for_qty,
        v1.new_v1_for_qty,
        o.old_for_qty,
        o.source,
        p.type AS previous_type,
        v1.type AS new_v1_type
    FROM actual_sales_data a
    INNER JOIN previous_forecast p
        ON a.store_code = p.store_code
       AND a.dish_unicode = p.dish_unicode
       AND a.ds = p.target_ds
    INNER JOIN new_v1_forecast v1
        ON a.store_code = v1.store_code
       AND a.dish_unicode = v1.dish_unicode
       AND a.ds = v1.target_ds
       AND NVL(p.type, '') = NVL(v1.type, '')
    INNER JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND p.previous_for_qty IS NOT NULL
      AND v1.new_v1_for_qty IS NOT NULL
      AND o.old_for_qty IS NOT NULL
),

metrics AS (
    SELECT
        target_ds,

        SUM(ABS(sale_quantity - new_v1_for_qty))
            / SUM(sale_quantity) AS new_v1_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - new_v1_for_qty) > 5
                AND ABS(sale_quantity - new_v1_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS new_v1_badcase_rate,

        SUM(
            IF(
                new_v1_for_qty > sale_quantity,
                new_v1_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS new_v1_positive_deviation,

        SUM(
            IF(
                new_v1_for_qty < sale_quantity,
                sale_quantity - new_v1_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS new_v1_negative_deviation,

        SUM(
            ABS(
                sale_quantity
                - 0.5 * (new_v1_for_qty + old_for_qty)
            )
        ) / SUM(sale_quantity) AS new_v1_concat_deviation,

        SUM(ABS(sale_quantity - previous_for_qty))
            / SUM(sale_quantity) AS previous_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - previous_for_qty) > 5
                AND ABS(sale_quantity - previous_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS previous_badcase_rate,

        SUM(
            IF(
                previous_for_qty > sale_quantity,
                previous_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS previous_positive_deviation,

        SUM(
            IF(
                previous_for_qty < sale_quantity,
                sale_quantity - previous_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS previous_negative_deviation,

        SUM(
            ABS(
                sale_quantity
                - 0.5 * (previous_for_qty + old_for_qty)
            )
        ) / SUM(sale_quantity) AS previous_concat_deviation,

        SUM(ABS(sale_quantity - old_for_qty))
            / SUM(sale_quantity) AS old_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - old_for_qty) > 5
                AND ABS(sale_quantity - old_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        SUM(
            IF(
                old_for_qty > sale_quantity,
                old_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS old_positive_deviation,

        SUM(
            IF(
                old_for_qty < sale_quantity,
                sale_quantity - old_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS old_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(old_for_qty) AS old_pre_sum,
        SUM(previous_for_qty) AS previous_pre_sum,
        SUM(new_v1_for_qty) AS new_v1_pre_sum

    FROM base
    WHERE target_ds >= '20260510'
    GROUP BY target_ds
)

SELECT
    target_ds,

    ROUND(
        new_v1_comprehensive_deviation,
        4
    ) AS new_v1_comprehensive_deviation,

    ROUND(
        new_v1_concat_deviation,
        4
    ) AS new_v1_concat_deviation,

    ROUND(
        new_v1_badcase_rate,
        4
    ) AS new_v1_badcase_rate,

    ROUND(
        new_v1_positive_deviation,
        4
    ) AS new_v1_positive_deviation,

    ROUND(
        new_v1_negative_deviation,
        4
    ) AS new_v1_negative_deviation,

    ROUND(
        previous_comprehensive_deviation,
        4
    ) AS previous_comprehensive_deviation,

    ROUND(
        previous_concat_deviation,
        4
    ) AS previous_concat_deviation,

    ROUND(
        previous_badcase_rate,
        4
    ) AS previous_badcase_rate,

    ROUND(
        previous_positive_deviation,
        4
    ) AS previous_positive_deviation,

    ROUND(
        previous_negative_deviation,
        4
    ) AS previous_negative_deviation,

    ROUND(
        old_comprehensive_deviation,
        4
    ) AS old_comprehensive_deviation,

    ROUND(
        old_badcase_rate,
        4
    ) AS old_badcase_rate,

    ROUND(
        old_positive_deviation,
        4
    ) AS old_positive_deviation,

    ROUND(
        old_negative_deviation,
        4
    ) AS old_negative_deviation,

    ROUND(
        previous_comprehensive_deviation
        - new_v1_comprehensive_deviation,
        4
    ) AS v1_vs_previous_deviation_improve,

    ROUND(
        previous_badcase_rate
        - new_v1_badcase_rate,
        4
    ) AS v1_vs_previous_badcase_improve,

    ROUND(
        old_comprehensive_deviation
        - new_v1_comprehensive_deviation,
        4
    ) AS v1_vs_old_deviation_improve,

    ROUND(
        old_badcase_rate
        - new_v1_badcase_rate,
        4
    ) AS v1_vs_old_badcase_improve,

    cnt,
    total_sale_quantity,
    old_pre_sum,
    previous_pre_sum,
    new_v1_pre_sum

FROM metrics
ORDER BY target_ds DESC;


----
SET odps.sql.select.output.showcolumntype = true;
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
        GROUP BY
            dish_connect_stan_id,
            ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

previous_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS previous_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

new_v1_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_v1_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_v1_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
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
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds >= '20260501'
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
      AND source = 'lgbm_stats'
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
        p.previous_for_qty,
        v1.new_v1_for_qty,
        o.old_for_qty,
        o.source,
        p.type AS previous_type,
        v1.type AS new_v1_type
    FROM actual_sales_data a
    INNER JOIN previous_forecast p
        ON a.store_code = p.store_code
       AND a.dish_unicode = p.dish_unicode
       AND a.ds = p.target_ds
    INNER JOIN new_v1_forecast v1
        ON a.store_code = v1.store_code
       AND a.dish_unicode = v1.dish_unicode
       AND a.ds = v1.target_ds
       AND NVL(p.type, '') = NVL(v1.type, '')
    INNER JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND p.previous_for_qty IS NOT NULL
      AND v1.new_v1_for_qty IS NOT NULL
      AND o.old_for_qty IS NOT NULL
),

metrics AS (
    SELECT

        SUM(ABS(sale_quantity - new_v1_for_qty))
            / SUM(sale_quantity) AS new_v1_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - new_v1_for_qty) > 5
                AND ABS(sale_quantity - new_v1_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS new_v1_badcase_rate,

        SUM(
            IF(
                new_v1_for_qty > sale_quantity,
                new_v1_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS new_v1_positive_deviation,

        SUM(
            IF(
                new_v1_for_qty < sale_quantity,
                sale_quantity - new_v1_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS new_v1_negative_deviation,

        SUM(
            ABS(
                sale_quantity
                - 0.5 * (new_v1_for_qty + old_for_qty)
            )
        ) / SUM(sale_quantity) AS new_v1_concat_deviation,

        SUM(ABS(sale_quantity - previous_for_qty))
            / SUM(sale_quantity) AS previous_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - previous_for_qty) > 5
                AND ABS(sale_quantity - previous_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS previous_badcase_rate,

        SUM(
            IF(
                previous_for_qty > sale_quantity,
                previous_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS previous_positive_deviation,

        SUM(
            IF(
                previous_for_qty < sale_quantity,
                sale_quantity - previous_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS previous_negative_deviation,

        SUM(
            ABS(
                sale_quantity
                - 0.5 * (previous_for_qty + old_for_qty)
            )
        ) / SUM(sale_quantity) AS previous_concat_deviation,

        SUM(ABS(sale_quantity - old_for_qty))
            / SUM(sale_quantity) AS old_comprehensive_deviation,

        SUM(
            IF(
                ABS(sale_quantity - old_for_qty) > 5
                AND ABS(sale_quantity - old_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        SUM(
            IF(
                old_for_qty > sale_quantity,
                old_for_qty - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS old_positive_deviation,

        SUM(
            IF(
                old_for_qty < sale_quantity,
                sale_quantity - old_for_qty,
                0
            )
        ) / SUM(sale_quantity) AS old_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(old_for_qty) AS old_pre_sum,
        SUM(previous_for_qty) AS previous_pre_sum,
        SUM(new_v1_for_qty) AS new_v1_pre_sum

    FROM base
    WHERE target_ds >= '20260716' and target_ds<='20260720'
)

SELECT

    ROUND(
        new_v1_comprehensive_deviation,
        4
    ) AS new_v1_comprehensive_deviation,

    ROUND(
        new_v1_concat_deviation,
        4
    ) AS new_v1_concat_deviation,

    ROUND(
        new_v1_badcase_rate,
        4
    ) AS new_v1_badcase_rate,

    ROUND(
        new_v1_positive_deviation,
        4
    ) AS new_v1_positive_deviation,

    ROUND(
        new_v1_negative_deviation,
        4
    ) AS new_v1_negative_deviation,

    ROUND(
        previous_comprehensive_deviation,
        4
    ) AS previous_comprehensive_deviation,

    ROUND(
        previous_concat_deviation,
        4
    ) AS previous_concat_deviation,

    ROUND(
        previous_badcase_rate,
        4
    ) AS previous_badcase_rate,

    ROUND(
        previous_positive_deviation,
        4
    ) AS previous_positive_deviation,

    ROUND(
        previous_negative_deviation,
        4
    ) AS previous_negative_deviation,

    ROUND(
        old_comprehensive_deviation,
        4
    ) AS old_comprehensive_deviation,

    ROUND(
        old_badcase_rate,
        4
    ) AS old_badcase_rate,

    ROUND(
        old_positive_deviation,
        4
    ) AS old_positive_deviation,

    ROUND(
        old_negative_deviation,
        4
    ) AS old_negative_deviation,

    ROUND(
        previous_comprehensive_deviation
        - new_v1_comprehensive_deviation,
        4
    ) AS v1_vs_previous_deviation_improve,

    ROUND(
        previous_badcase_rate
        - new_v1_badcase_rate,
        4
    ) AS v1_vs_previous_badcase_improve,

    ROUND(
        old_comprehensive_deviation
        - new_v1_comprehensive_deviation,
        4
    ) AS v1_vs_old_deviation_improve,

    ROUND(
        old_badcase_rate
        - new_v1_badcase_rate,
        4
    ) AS v1_vs_old_badcase_improve,

    cnt,
    total_sale_quantity,
    old_pre_sum,
    previous_pre_sum,
    new_v1_pre_sum

FROM metrics;


---
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025091008';