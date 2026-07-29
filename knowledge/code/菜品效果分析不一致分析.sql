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
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

-- old_table_forecast AS (
--     SELECT
--         store_code,
--         dish_unicode,
--         forecast_date AS target_ds,
--         MAX(forecast_qty) AS old_for_qty
--     FROM alg_prd.dwd_forecast_dish_sale_model_di
--     WHERE ds >= '20260501' and source='lgbm_stats'
--       AND forecast_date = REPLACE(
--             CAST(
--                 DATE_SUB(
--                     TO_DATE(ds, 'YYYYMMDD'),
--                     -CAST(${forecast_gap} AS INT)
--                 ) AS STRING
--             ),
--             '-',
--             ''
--           )
--     GROUP BY
--         store_code,
--         dish_unicode,
--         forecast_date
-- ),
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
                    -CAST(${forecast_gap} AS INT)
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
    where type ='high' and target_ds>='20260620'
    GROUP BY target_ds,type
)

SELECT
    target_ds,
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

FROM metrics
ORDER BY target_ds,type;

---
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
    WHERE ds >= '20260501' and source='lgbm_stats'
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
        forecast_date,source
),
-- old_table_forecast AS (
--     SELECT
--         store_code,
--         dish_unicode,
--         forecast_date AS target_ds,
--         MAX(forecast_qty) AS old_for_qty,
--         source
--     FROM alg_prd.dws_forecast_dish_sale_result_di
--     WHERE ds >= '20260501'
--       AND forecast_date = REPLACE(
--             CAST(
--                 DATE_SUB(
--                     TO_DATE(ds, 'YYYYMMDD'),
--                     -CAST(${forecast_gap} AS INT)
--                 ) AS STRING
--             ),
--             '-',
--             ''
--           )
--     GROUP BY
--         store_code,
--         dish_unicode,
--         forecast_date,source
-- ),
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
    WHERE a.sale_quantity >=0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
        type,
        source,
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
    where target_ds>=20260510 and target_ds<=20260519
    GROUP BY type,source
)

SELECT
    type,
    source,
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

FROM metrics
ORDER BY type,source;

--
---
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
    WHERE ds >= '20260501' and source='lgbm_stats'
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
        forecast_date,source
),
-- old_table_forecast AS (
--     SELECT
--         store_code,
--         dish_unicode,
--         forecast_date AS target_ds,
--         MAX(forecast_qty) AS old_for_qty,
--         source
--     FROM alg_prd.dws_forecast_dish_sale_result_di
--     WHERE ds >= '20260501'
--       AND forecast_date = REPLACE(
--             CAST(
--                 DATE_SUB(
--                     TO_DATE(ds, 'YYYYMMDD'),
--                     -CAST(${forecast_gap} AS INT)
--                 ) AS STRING
--             ),
--             '-',
--             ''
--           )
--     GROUP BY
--         store_code,
--         dish_unicode,
--         forecast_date,source
-- ),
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
    INNER JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity >=0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''  and o.old_for_qty is not NULL 
),

metrics AS (
    SELECT
    target_ds,
        source,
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
    where target_ds>=20260510 
    GROUP BY source,target_ds
)

SELECT
    target_ds,
    source,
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

FROM metrics
ORDER BY source,target_ds;
 ----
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
        MAX(forecast_qty) AS old_for_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
    where 
    type = 'high'
    -- and 
    -- target_ds>=20260510
)

SELECT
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
;

--
SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260520' 
 GROUP BY forecast_date;

 --
 SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260520'
 GROUP BY forecast_date;
---
SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260521' and source='muti_level_lgb'
 GROUP BY forecast_date;

 --
 SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260521' and source='lgbm_stats'
 GROUP BY forecast_date;
 --
  --
 SELECT
  forecast_date,avg(forecast_qty)
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260520'
 GROUP BY forecast_date;
  --
 SELECT
  forecast_date,avg(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260520'
 GROUP BY forecast_date;


 --
 WITH new_ver AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date
    FROM alg_prd_dev.dws_forecast_dish_sale_result_di
    WHERE ds = '20260520'
      AND source = 'muti_level_lgb'
),

old_ver AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = '20260520'
      AND source = 'lgbm_stats'
)

SELECT
    COUNT(1) AS overlap_cnt,
    (SELECT COUNT(1) FROM new_ver) AS new_cnt,
    (SELECT COUNT(1) FROM old_ver) AS old_cnt,

    COUNT(1) * 1.0 /
    (SELECT COUNT(1) FROM old_ver) AS overlap_ratio_old,

    COUNT(1) * 1.0 /
    (SELECT COUNT(1) FROM new_ver) AS overlap_ratio_new

FROM new_ver n
JOIN old_ver o
ON n.store_code = o.store_code
AND n.dish_unicode = o.dish_unicode
AND n.forecast_date = o.forecast_date;

---
WITH new_ver AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty AS new_qty
    FROM alg_prd_dev.dws_forecast_dish_sale_result_di
    WHERE ds = '20260520'
      AND source = 'muti_level_lgb'
),

old_ver AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty AS old_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = '20260520'
      AND source = 'lgbm_stats'
),

compare AS (
    SELECT
        n.store_code,
        n.dish_unicode,
        n.forecast_date,

        n.new_qty,
        o.old_qty,

        n.new_qty - o.old_qty AS diff,

        ABS(n.new_qty - o.old_qty) AS abs_diff,

        CASE
            WHEN o.old_qty = 0 THEN NULL
            ELSE ABS(n.new_qty - o.old_qty) / o.old_qty
        END AS relative_diff

    FROM new_ver n
    JOIN old_ver o
      ON n.store_code = o.store_code
     AND n.dish_unicode = o.dish_unicode
     AND n.forecast_date = o.forecast_date
)

SELECT
    COUNT(1) AS overlap_cnt,

    AVG(diff) AS avg_diff,

    AVG(abs_diff) AS avg_abs_diff,

    AVG(relative_diff) AS avg_relative_diff


FROM compare;
--

SELECT
  source,COUNT(1)
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260520' and forecast_date='20260522'
 GROUP BY source;

 --
 SELECT
  source,COUNT(1)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260521' and forecast_date='20260522'
 GROUP BY source;

 --
 WITH old_data AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        ds
    FROM alg_prd.ods_takeaway_forecast_dish_di
    WHERE ds = '20260520'
),
new_data AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        ds
    FROM alg_prd_dev.ods_takeaway_forecast_dish_di
    WHERE ds = '20260520'
),
diff_data AS (
    SELECT n.*
    FROM new_data n
    LEFT JOIN old_data o
        ON n.store_code = o.store_code
       AND n.dish_code = o.dish_code
       AND n.dish_unicode = o.dish_unicode
       AND n.ds = o.ds
    WHERE o.store_code IS NULL
)

SELECT
    COUNT(*) AS diff_cnt,
    SUM(CASE WHEN s.item_ipms_code IS NULL OR s.item_ipms_code = '' THEN 1 ELSE 0 END) AS item_ipms_code_null_cnt,
    SUM(CASE WHEN s.item_ipms_code IS NOT NULL AND s.item_ipms_code <> '' THEN 1 ELSE 0 END) AS item_ipms_code_not_null_cnt
FROM diff_data d
LEFT JOIN cmdm.dim_pub_store_basic b
    ON d.store_code = b.store_code
   AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN udi.src_yx_dws_biz_item_status_f_di s
    ON s.sap_shop_code = b.sap_store_id
   AND s.ds = '20260520'
   AND s.item_ipms_sku_code = d.dish_unicode
   AND s.shelf_status <> '下架'
;

---
WITH old_data AS (
    SELECT store_code, dish_code, dish_unicode, ds
    FROM alg_prd.ods_takeaway_forecast_dish_di
    WHERE ds = '20260520'
),
new_data AS (
    SELECT store_code, store_name, dish_code, dish_unicode, dish_name, sale_quantity, ds
    FROM alg_prd_dev.ods_takeaway_forecast_dish_di
    WHERE ds = '20260520'
),
diff_data AS (
    SELECT n.*
    FROM new_data n
    LEFT JOIN old_data o
        ON n.store_code = o.store_code
       AND n.dish_code = o.dish_code
       AND n.dish_unicode = o.dish_unicode
       AND n.ds = o.ds
    WHERE o.store_code IS NULL
)

SELECT
    d.store_code,
    d.store_name,
    d.dish_code,
    d.dish_unicode,
    d.dish_name,
    d.sale_quantity,
    s.item_ipms_code,
    s.item_ipms_sku_code,
    s.shelf_status
FROM diff_data d
LEFT JOIN cmdm.dim_pub_store_basic b
    ON d.store_code = b.store_code
   AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN udi.src_yx_dws_biz_item_status_f_di s
    ON s.sap_shop_code = b.sap_store_id
   AND s.ds = '20260520'
   AND s.item_ipms_sku_code = d.dish_unicode
   AND s.shelf_status <> '下架'
LIMIT 100;

---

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
      AND source = 'lgbm_stats'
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

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
        n.new_for_qty,
        o.old_for_qty,
        o.source,
        s2.source2,
        n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    INNER  JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    LEFT JOIN source2_table s2
        ON a.store_code = s2.store_code
       AND a.dish_unicode = s2.dish_unicode
       AND a.ds = s2.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
        source,
        source2,

        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,

        SUM(ABS(sale_quantity - NVL(0.5 * (new_for_qty + old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,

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
        SUM(old_for_qty) AS old_pre_sum,
        SUM(new_for_qty) AS sum_for_qty,
        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

    FROM base
    WHERE target_ds >= '20260510'
      AND target_ds <= '20260519'
    GROUP BY
        source,
        source2
)

SELECT
    source,
    source2,

    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(concat_comprehensive_deviation, 4) AS concat_comprehensive_deviation,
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
ORDER BY
    source,
    source2;


---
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
          ) and  source='lgbm_stats'
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        sum(forecast_qty) as old_for_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
        n.new_for_qty,
        o.old_for_qty,
        o.source2,
        n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    INNER  JOIN source2_table o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL and o.old_for_qty is not NULL and n.new_for_qty is not NULL 
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
    target_ds,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,

        SUM(ABS(sale_quantity - NVL(0.5 * (new_for_qty + old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,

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
        SUM(old_for_qty) AS old_pre_sum,
        SUM(new_for_qty) AS sum_for_qty,
        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

    FROM base
    WHERE target_ds >= '20260510'
    GROUP BY
        target_ds
)

SELECT
    target_ds,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(concat_comprehensive_deviation, 4) AS concat_comprehensive_deviation,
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
ORDER BY
    target_ds;


--- 线上整体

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
      AND source = 'lgbm_stats'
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

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
        n.new_for_qty,
        o.old_for_qty,
        o.source,
        n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    INNER  JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL and o.old_for_qty is not NULL and n.new_for_qty is not NULL 
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
    target_ds,
        source,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,

        SUM(ABS(sale_quantity - NVL(0.5 * (new_for_qty + old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,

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
        SUM(old_for_qty) AS old_pre_sum,
        SUM(new_for_qty) AS sum_for_qty,
        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

    FROM base
    WHERE target_ds >= '20260510'
    GROUP BY
        source,target_ds
)

SELECT
    target_ds,
    source,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(concat_comprehensive_deviation, 4) AS concat_comprehensive_deviation,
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
ORDER BY
    source,target_ds;


---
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

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
      AND s.forecast_qty IS NOT NULL
),

metrics AS (
    SELECT
        target_ds,
        source2,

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
    WHERE target_ds >= '20260510' 
    GROUP BY
        target_ds,
        source2
)

SELECT
    target_ds,
    source2,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
ORDER BY
    source2,
    target_ds;




---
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

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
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
      AND s.forecast_qty IS NOT NULL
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
    WHERE target_ds >= '20260510'  and source2 !='dish_new_v2'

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




----
SELECT
    ds,
    forecast_date AS target_ds,
    source,
    COUNT(1),
    sum(forecast_qty)
FROM alg_prd.dws_forecast_dish_sale_result_di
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
GROUP BY
    ds,
    forecast_date,
    source;