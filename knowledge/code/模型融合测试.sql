--odps sql 
--********************************************************************--
--创建时间:2026-06-26 15:44:26
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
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
          AND ds>=${bizdate_7} and ds<=${bizdate}
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE  ds>=${bizdate_7} and ds<=${bizdate}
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
    WHERE  ds>=${bizdate_7} and ds<=${bizdate}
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
    WHERE  ds>=${bizdate_7} and ds<=${bizdate}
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
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND o.old_for_qty IS NOT NULL
      AND n.new_for_qty IS NOT NULL
),

eval_base AS (
    SELECT *
    FROM base
    WHERE target_ds >= REPLACE(
        CAST(DATE_SUB(TO_DATE('${bizdate}', 'YYYYMMDD'), 6) AS STRING),
        '-',
        ''
    )
      AND target_ds <= '${bizdate}'
),

weight_grid AS (
    SELECT
        CAST(id AS DOUBLE) / 100.0 AS new_weight
    FROM (
        SELECT explode(sequence(0, 100)) AS id
    ) t
),

fusion_eval AS (
    SELECT /*+ MAPJOIN(w) */
        w.new_weight,
        1 - w.new_weight AS old_weight,

        SUM(
            ABS(
                sale_quantity -
                (
                    w.new_weight * new_for_qty
                    + (1 - w.new_weight) * old_for_qty
                )
            )
        ) / SUM(sale_quantity) AS fusion_comprehensive_deviation,

        SUM(ABS(sale_quantity - new_for_qty)) / SUM(sale_quantity)
            AS new_comprehensive_deviation,

        SUM(ABS(sale_quantity - old_for_qty)) / SUM(sale_quantity)
            AS old_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(
                    sale_quantity -
                    (
                        w.new_weight * new_for_qty
                        + (1 - w.new_weight) * old_for_qty
                    )
                ) > 5
                AND ABS(
                    sale_quantity -
                    (
                        w.new_weight * new_for_qty
                        + (1 - w.new_weight) * old_for_qty
                    )
                ) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS fusion_badcase_rate,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - new_for_qty) > 5
                AND ABS(sale_quantity - new_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS new_badcase_rate,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - old_for_qty) > 5
                AND ABS(sale_quantity - old_for_qty) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(new_for_qty) AS new_pre_sum,
        SUM(old_for_qty) AS old_pre_sum,
        SUM(
            w.new_weight * new_for_qty
            + (1 - w.new_weight) * old_for_qty
        ) AS fusion_pre_sum

    FROM eval_base b
    JOIN weight_grid w
      ON b.target_ds IS NOT NULL
    GROUP BY
        w.new_weight
),

best_weight AS (
    SELECT *,1 as tag
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                ORDER BY
                    fusion_comprehensive_deviation ASC,
                    fusion_badcase_rate ASC,
                    new_weight DESC
            ) AS rn
        FROM fusion_eval
    ) t
    WHERE rn = 1
)
,evalute_result as (
SELECT
    new_weight,
    old_weight,

    ROUND(fusion_comprehensive_deviation, 4) AS fusion_comprehensive_deviation,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(old_comprehensive_deviation, 4) AS old_comprehensive_deviation,

    ROUND(fusion_badcase_rate, 4) AS fusion_badcase_rate,
    ROUND(new_badcase_rate, 4) AS new_badcase_rate,
    ROUND(old_badcase_rate, 4) AS old_badcase_rate,

    ROUND(new_comprehensive_deviation - fusion_comprehensive_deviation, 4)
        AS fusion_improve_vs_new,

    ROUND(old_comprehensive_deviation - fusion_comprehensive_deviation, 4)
        AS fusion_improve_vs_old,

    ROUND(new_badcase_rate - fusion_badcase_rate, 4)
        AS fusion_badcase_improve_vs_new,

    ROUND(old_badcase_rate - fusion_badcase_rate, 4)
        AS fusion_badcase_improve_vs_old,

    cnt,
    total_sale_quantity,
    ROUND(new_pre_sum, 2) AS new_pre_sum,
    ROUND(old_pre_sum, 2) AS old_pre_sum,
    ROUND(fusion_pre_sum, 2) AS fusion_pre_sum

FROM best_weight)
-- SELECT * from evalute_result;
,

new_forecast_latest AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_for_qty,
        type,
        1 as tag
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds = ${bizdate}
      AND ds = anchor_ds
),

old_table_forecast_latest AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        MAX(forecast_qty) AS old_for_qty,
        source
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds = ${bizdate}
      AND source = 'lgbm_stats'
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),
future_pred AS (

SELECT
    n.store_code,
    n.dish_unicode,
    n.target_ds,

    n.new_for_qty,
    o.old_for_qty,

    bw.new_weight,
    bw.old_weight,

    bw.new_weight * n.new_for_qty
    +
    bw.old_weight * o.old_for_qty
        AS fusion_for_qty

FROM new_forecast_latest n
JOIN old_table_forecast_latest o
  ON n.store_code=o.store_code
 AND n.dish_unicode=o.dish_unicode
 AND n.target_ds=o.target_ds

JOIN best_weight bw
ON  n.tag = bw.tag and n.target_ds IS NOT NULL

)
SELECT * from future_pred;

--
---- 对比旧版本 + 新版本 + 融合版本
set odps.sql.type.system.odps2 = true;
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
          )
      AND source = 'lgbm_stats'
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

fusion_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        MAX(forecast_qty) AS fusion_for_qty,
        MAX(calc_log) AS fusion_calc_log,
        MAX(version) AS fusion_version
    FROM alg_prd_dev.dwd_forecast_dish_sale_model_di
    WHERE ds >= '20260501'
      AND source = 'model_weighted'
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
        f.fusion_for_qty,

        o.source AS old_source,
        n.type AS new_type,
        f.fusion_calc_log,
        f.fusion_version

    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    INNER JOIN old_table_forecast o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    INNER JOIN fusion_forecast f
        ON a.store_code = f.store_code
       AND a.dish_unicode = f.dish_unicode
       AND a.ds = f.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND n.new_for_qty IS NOT NULL
      AND o.old_for_qty IS NOT NULL
      AND f.fusion_for_qty IS NOT NULL
),

metrics AS (
    SELECT
target_ds,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,
        SUM(ABS(sale_quantity - NVL(old_for_qty, 0))) / SUM(sale_quantity) AS old_comprehensive_deviation,
        SUM(ABS(sale_quantity - NVL(fusion_for_qty, 0))) / SUM(sale_quantity) AS fusion_comprehensive_deviation,

        SUM(ABS(sale_quantity - NVL(0.5 * (new_for_qty + old_for_qty), 0))) / SUM(sale_quantity) AS concat_05_comprehensive_deviation,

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
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(fusion_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(fusion_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS fusion_badcase_rate,

        SUM(
            IF(NVL(new_for_qty, 0) > sale_quantity, NVL(new_for_qty, 0) - sale_quantity, 0)
        ) / SUM(sale_quantity) AS new_positive_deviation,

        SUM(
            IF(NVL(new_for_qty, 0) < sale_quantity, sale_quantity - NVL(new_for_qty, 0), 0)
        ) / SUM(sale_quantity) AS new_negative_deviation,

        SUM(
            IF(NVL(old_for_qty, 0) > sale_quantity, NVL(old_for_qty, 0) - sale_quantity, 0)
        ) / SUM(sale_quantity) AS old_positive_deviation,

        SUM(
            IF(NVL(old_for_qty, 0) < sale_quantity, sale_quantity - NVL(old_for_qty, 0), 0)
        ) / SUM(sale_quantity) AS old_negative_deviation,

        SUM(
            IF(NVL(fusion_for_qty, 0) > sale_quantity, NVL(fusion_for_qty, 0) - sale_quantity, 0)
        ) / SUM(sale_quantity) AS fusion_positive_deviation,

        SUM(
            IF(NVL(fusion_for_qty, 0) < sale_quantity, sale_quantity - NVL(fusion_for_qty, 0), 0)
        ) / SUM(sale_quantity) AS fusion_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,

        SUM(new_for_qty) AS new_pre_sum,
        SUM(old_for_qty) AS old_pre_sum,
        SUM(fusion_for_qty) AS fusion_pre_sum,

        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt,
        SUM(IF(new_for_qty IS NOT NULL, 1, 0)) AS new_hit_cnt,
        SUM(IF(fusion_for_qty IS NOT NULL, 1, 0)) AS fusion_hit_cnt

    FROM base
    WHERE target_ds >= '20260510'
  GROUP BY target_ds
)

SELECT
target_ds,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(old_comprehensive_deviation, 4) AS old_comprehensive_deviation,
    ROUND(fusion_comprehensive_deviation, 4) AS fusion_comprehensive_deviation,
    ROUND(concat_05_comprehensive_deviation, 4) AS concat_05_comprehensive_deviation,

    ROUND(new_badcase_rate, 4) AS new_badcase_rate,
    ROUND(old_badcase_rate, 4) AS old_badcase_rate,
    ROUND(fusion_badcase_rate, 4) AS fusion_badcase_rate,

    ROUND(new_positive_deviation, 4) AS new_positive_deviation,
    ROUND(new_negative_deviation, 4) AS new_negative_deviation,

    ROUND(old_positive_deviation, 4) AS old_positive_deviation,
    ROUND(old_negative_deviation, 4) AS old_negative_deviation,

    ROUND(fusion_positive_deviation, 4) AS fusion_positive_deviation,
    ROUND(fusion_negative_deviation, 4) AS fusion_negative_deviation,

    ROUND(old_comprehensive_deviation - new_comprehensive_deviation, 4) AS new_improve_vs_old,
    ROUND(old_comprehensive_deviation - fusion_comprehensive_deviation, 4) AS fusion_improve_vs_old,
    ROUND(new_comprehensive_deviation - fusion_comprehensive_deviation, 4) AS fusion_improve_vs_new,

    ROUND(old_badcase_rate - new_badcase_rate, 4) AS new_badcase_improve_vs_old,
    ROUND(old_badcase_rate - fusion_badcase_rate, 4) AS fusion_badcase_improve_vs_old,
    ROUND(new_badcase_rate - fusion_badcase_rate, 4) AS fusion_badcase_improve_vs_new,

    cnt,
    total_sale_quantity,

    ROUND(new_pre_sum, 2) AS new_pre_sum,
    ROUND(old_pre_sum, 2) AS old_pre_sum,
    ROUND(fusion_pre_sum, 2) AS fusion_pre_sum,

    old_hit_cnt,
    new_hit_cnt,
    fusion_hit_cnt

FROM metrics
ORDER BY target_ds DESC 
;