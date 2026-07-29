--odps sql 
--********************************************************************--
--创建时间:2026-05-21 10:32:53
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
-- SELECT * from future_pred;

INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_sale_model_di PARTITION (ds='${bizdate}', source='model_weighted')
SELECT
    store_code,
    dish_unicode,
    target_ds AS forecast_date,
    fusion_for_qty AS forecast_qty,
    CONCAT(
        'new_for_qty=', CAST(ROUND(new_for_qty, 4) AS STRING),
        ';old_for_qty=', CAST(ROUND(old_for_qty, 4) AS STRING),
        ';new_weight=', CAST(ROUND(new_weight, 4) AS STRING),
        ';old_weight=', CAST(ROUND(old_weight, 4) AS STRING),
        ';fusion_for_qty=', CAST(ROUND(fusion_for_qty, 4) AS STRING)
    ) AS calc_log,

    'model_weighted' AS version

FROM future_pred
WHERE fusion_for_qty IS NOT NULL;

---

-- SELECT
--   anchor_ds,
--   target_ds,sum(model_pred)
--  FROM argo_2.src_oss_muti_model_forecast_end
--  WHERE ds = '20260520' and anchor_ds =ds
--  GROUP BY anchor_ds,target_ds;

-- ---
-- SELECT
--   forecast_date,
--   sum(forecast_qty)

--  FROM alg_prd_dev.dwd_forecast_dish_sale_model_di
--  WHERE ds = '20260520' 
--  AND source = 'muti_level_lgb' GROUP BY forecast_date;
--  --
--      SELECT
--         anchor_ds,
--         target_ds AS forecast_date,
--         store_code,
--         dish_unicode,
--         model_pred,
--         ds,
--         type AS calc_log
--     FROM argo_2.src_oss_muti_model_forecast_end
--     WHERE ds = ${bizdate} and dish_unicode='';

-- SELECT
--   source,forecast_date,SUM(forecast_qty)
--  FROM alg_prd.dwd_forecast_dish_sale_model_di
--  WHERE ds = '20260520' 
--  AND (source = 'muti_level_lgb' or source='lgbm_stats' )
--  GROUP BY source,forecast_date;

