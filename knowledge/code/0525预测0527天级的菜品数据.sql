--odps sql 
--********************************************************************--
--创建时间:2026-05-28 17:19:24
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH real_and_strategy AS (
    SELECT
        CAST(forecast_date AS STRING) AS target_date,
        CAST(store_code AS STRING) AS store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '') AS dish_unicode,
        CAST(hh AS BIGINT) AS hh,
        CAST(hour_real_qty AS DOUBLE) AS hour_real_qty,
        CAST(hour_forecast_qty_raw AS DOUBLE) AS strategy_hour_pred
    FROM argo_2.dwd_dish_hour_forecast_monitor_df
    WHERE ds = '20260527'
      AND forecast_date = '20260527'
),

temporal_pred AS (
    SELECT
        CAST(target_date AS STRING) AS target_date,
        CAST(store_code AS STRING) AS store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '') AS dish_unicode,
        CAST(hh AS BIGINT) AS hh,
        CAST(hour_pred AS DOUBLE) AS temporal_hour_pred
    FROM argo_2_dev.src_0527_hour_pred_22
    WHERE pt = '20260527'
      AND target_date = '20260527'
),

joined AS (
    SELECT
        r.target_date,
        r.store_code,
        r.dish_unicode,
        r.hh,
        r.hour_real_qty,
        r.strategy_hour_pred,
        t.temporal_hour_pred
    FROM real_and_strategy r
    LEFT JOIN temporal_pred t
        ON r.target_date = t.target_date
       AND r.store_code = t.store_code
       AND r.dish_unicode = t.dish_unicode
       AND r.hh = t.hh
)

SELECT
    'strategy_hour_forecast' AS model_name,
    COUNT(*) AS row_cnt,
    SUM(hour_real_qty) AS real_qty_sum,
    SUM(strategy_hour_pred) AS pred_qty_sum,
    SUM(ABS(strategy_hour_pred - hour_real_qty)) AS abs_error_sum,
    SUM(ABS(strategy_hour_pred - hour_real_qty)) / SUM(ABS(hour_real_qty)) AS wmape
FROM joined
WHERE hour_real_qty IS NOT NULL

UNION ALL

SELECT
    'temporal_hour_forecast' AS model_name,
    COUNT(*) AS row_cnt,
    SUM(hour_real_qty) AS real_qty_sum,
    SUM(temporal_hour_pred) AS pred_qty_sum,
    SUM(ABS(temporal_hour_pred - hour_real_qty)) AS abs_error_sum,
    SUM(ABS(temporal_hour_pred - hour_real_qty)) / SUM(ABS(hour_real_qty)) AS wmape
FROM joined
WHERE hour_real_qty IS NOT NULL
  AND temporal_hour_pred IS NOT NULL;


SELECT COUNT(*)
FROM argo_2_dev.src_0527_hour_pred_22
WHERE pt = '20260527';



---规则策略和时序模型wmape
WITH real_and_strategy AS (
    SELECT
        CAST(forecast_date AS STRING) AS target_date,
        CAST(store_code AS STRING) AS store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '') AS dish_unicode,
        CAST(hh AS BIGINT) AS hh,
        CAST(hour_real_qty AS DOUBLE) AS hour_real_qty,
        CAST(hour_forecast_qty_raw AS DOUBLE) AS strategy_hour_pred
    FROM argo_2.dwd_dish_hour_forecast_monitor_df
    WHERE ds = '20260527'
      AND forecast_date = '20260527'
),

temporal_pred AS (
    SELECT
        CAST(target_date AS STRING) AS target_date,
        CAST(store_code AS STRING) AS store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '') AS dish_unicode,
        CAST(hh AS BIGINT) AS hh,
        CAST(hour_pred AS DOUBLE) AS temporal_hour_pred
    FROM argo_2_dev.src_0527_hour_pred_22
    WHERE pt = '20260527'
      AND target_date = '20260527'
),

joined AS (
    SELECT
        r.target_date,
        r.store_code,
        r.dish_unicode,
        r.hh,
        r.hour_real_qty,
        r.strategy_hour_pred,
        t.temporal_hour_pred
    FROM real_and_strategy r
    INNER JOIN temporal_pred t
        ON r.target_date = t.target_date
       AND r.store_code = t.store_code
       AND r.dish_unicode = t.dish_unicode
       AND r.hh = t.hh
    WHERE r.hour_real_qty IS NOT NULL
      AND r.strategy_hour_pred IS NOT NULL
      AND t.temporal_hour_pred IS NOT NULL
)

SELECT
    'strategy_hour_forecast' AS model_name,
    COUNT(*) AS row_cnt,
    SUM(hour_real_qty) AS real_qty_sum,
    SUM(strategy_hour_pred) AS pred_qty_sum,
    SUM(ABS(strategy_hour_pred - hour_real_qty)) AS abs_error_sum,
    SUM(ABS(strategy_hour_pred - hour_real_qty)) / SUM(ABS(hour_real_qty)) AS wmape
FROM joined

UNION ALL

SELECT
    'temporal_hour_forecast' AS model_name,
    COUNT(*) AS row_cnt,
    SUM(hour_real_qty) AS real_qty_sum,
    SUM(temporal_hour_pred) AS pred_qty_sum,
    SUM(ABS(temporal_hour_pred - hour_real_qty)) AS abs_error_sum,
    SUM(ABS(temporal_hour_pred - hour_real_qty)) / SUM(ABS(hour_real_qty)) AS wmape
FROM joined;


--时序模型：24 小时占比加和是否为 1
SELECT
    COUNT(*) AS group_cnt,
    SUM(CASE WHEN ABS(ratio_sum - 1) <= 0.000001 THEN 1 ELSE 0 END) AS ratio_ok_cnt,
    SUM(CASE WHEN ABS(ratio_sum - 1) > 0.000001 THEN 1 ELSE 0 END) AS ratio_bad_cnt,
    MIN(ratio_sum) AS min_ratio_sum,
    MAX(ratio_sum) AS max_ratio_sum,
    AVG(ratio_sum) AS avg_ratio_sum
FROM (
    SELECT
        target_date,
        store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '') AS dish_unicode,
        SUM(CAST(pred_hour_sale_ratio AS DOUBLE)) AS ratio_sum
    FROM argo_2_dev.src_0527_hour_pred_22
    WHERE pt = '20260527'
      AND target_date = '20260527'
    GROUP BY
        target_date,
        store_code,
        REGEXP_REPLACE(CAST(dish_unicode AS STRING), '^0+', '')
) t;


--这个看策略、时序、真实在 24 小时上的整体分布。
WITH real_strategy AS (
    SELECT
        CAST(hh AS BIGINT) AS hh,
        SUM(CAST(hour_real_qty AS DOUBLE)) AS real_qty,
        SUM(CAST(hour_forecast_qty_raw AS DOUBLE)) AS strategy_pred
    FROM argo_2.dwd_dish_hour_forecast_monitor_df
    WHERE ds = '20260527'
      AND forecast_date = '20260527'
    GROUP BY CAST(hh AS BIGINT)
),

temporal AS (
    SELECT
        CAST(hh AS BIGINT) AS hh,
        SUM(CAST(hour_pred AS DOUBLE)) AS temporal_pred
    FROM argo_2_dev.src_0527_hour_pred_22
    WHERE pt = '20260527'
      AND target_date = '20260527'
    GROUP BY CAST(hh AS BIGINT)
),

joined AS (
    SELECT
        r.hh,
        r.real_qty,
        r.strategy_pred,
        t.temporal_pred
    FROM real_strategy r
    LEFT JOIN temporal t
        ON r.hh = t.hh
)

SELECT
    hh,
    real_qty,
    real_qty / SUM(real_qty) OVER() AS real_ratio,
    strategy_pred,
    strategy_pred / SUM(strategy_pred) OVER() AS strategy_ratio,
    temporal_pred,
    temporal_pred / SUM(temporal_pred) OVER() AS temporal_ratio
FROM joined
ORDER BY hh;

--午晚高峰汇总：早餐/午餐/晚餐/夜宵占比
WITH real_strategy AS (
    SELECT
        CASE
            WHEN CAST(hh AS BIGINT) BETWEEN 6 AND 10 THEN 'breakfast'
            WHEN CAST(hh AS BIGINT) BETWEEN 11 AND 14 THEN 'lunch'
            WHEN CAST(hh AS BIGINT) BETWEEN 17 AND 21 THEN 'dinner'
            WHEN CAST(hh AS BIGINT) >= 22 OR CAST(hh AS BIGINT) <= 5 THEN 'late_night'
            ELSE 'other'
        END AS hour_bucket,
        SUM(CAST(hour_real_qty AS DOUBLE)) AS real_qty,
        SUM(CAST(hour_forecast_qty_raw AS DOUBLE)) AS strategy_pred
    FROM argo_2.dwd_dish_hour_forecast_monitor_df
    WHERE ds = '20260527'
      AND forecast_date = '20260527'
    GROUP BY
        CASE
            WHEN CAST(hh AS BIGINT) BETWEEN 6 AND 10 THEN 'breakfast'
            WHEN CAST(hh AS BIGINT) BETWEEN 11 AND 14 THEN 'lunch'
            WHEN CAST(hh AS BIGINT) BETWEEN 17 AND 21 THEN 'dinner'
            WHEN CAST(hh AS BIGINT) >= 22 OR CAST(hh AS BIGINT) <= 5 THEN 'late_night'
            ELSE 'other'
        END
),

temporal AS (
    SELECT
        CASE
            WHEN CAST(hh AS BIGINT) BETWEEN 6 AND 10 THEN 'breakfast'
            WHEN CAST(hh AS BIGINT) BETWEEN 11 AND 14 THEN 'lunch'
            WHEN CAST(hh AS BIGINT) BETWEEN 17 AND 21 THEN 'dinner'
            WHEN CAST(hh AS BIGINT) >= 22 OR CAST(hh AS BIGINT) <= 5 THEN 'late_night'
            ELSE 'other'
        END AS hour_bucket,
        SUM(CAST(hour_pred AS DOUBLE)) AS temporal_pred
    FROM argo_2_dev.src_0527_hour_pred_22
    WHERE pt = '20260527'
      AND target_date = '20260527'
    GROUP BY
        CASE
            WHEN CAST(hh AS BIGINT) BETWEEN 6 AND 10 THEN 'breakfast'
            WHEN CAST(hh AS BIGINT) BETWEEN 11 AND 14 THEN 'lunch'
            WHEN CAST(hh AS BIGINT) BETWEEN 17 AND 21 THEN 'dinner'
            WHEN CAST(hh AS BIGINT) >= 22 OR CAST(hh AS BIGINT) <= 5 THEN 'late_night'
            ELSE 'other'
        END
),

joined AS (
    SELECT
        r.hour_bucket,
        r.real_qty,
        r.strategy_pred,
        t.temporal_pred
    FROM real_strategy r
    LEFT JOIN temporal t
        ON r.hour_bucket = t.hour_bucket
)

SELECT
    hour_bucket,
    real_qty,
    real_qty / SUM(real_qty) OVER() AS real_ratio,
    strategy_pred,
    strategy_pred / SUM(strategy_pred) OVER() AS strategy_ratio,
    temporal_pred,
    temporal_pred / SUM(temporal_pred) OVER() AS temporal_ratio
FROM joined
ORDER BY
    CASE hour_bucket
        WHEN 'breakfast' THEN 1
        WHEN 'lunch' THEN 2
        WHEN 'dinner' THEN 3
        WHEN 'late_night' THEN 4
        ELSE 5
    END;