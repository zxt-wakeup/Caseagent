--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 训练样本宽表 — 日调度 INSERT
-- 源表:
--   argo_2_dev.dwd_jxc_dish_hour_sales_di
--   argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
-- DataWorks 配置:
--   调度周期: 天
--   参数: ${bizdate} = 业务日 yyyymmdd（通常 T+1，即昨天业务日）
--   上游依赖: 上述两张源表同 ds 分区就绪后再跑
-- 时间轴: 业务日 [D 08:00, D+1 08:00)，cutoff 9~23
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE argo_2_dev.dws_dish_seq2seq_train_sample_di PARTITION (ds = '${bizdate}')
WITH
store_dish_spine AS (
    SELECT
        shop_id,
        store_code,
        MAX(store_name) AS store_name,
        dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name
    FROM argo_2_dev.dwd_jxc_dish_hour_sales_di
    WHERE ds = '${bizdate}'
    GROUP BY
        shop_id,
        store_code,
        dish_code,
        dish_unicode
),
hour_seq_spine AS (
    SELECT
        h AS biz_hour,
        CASE
            WHEN h >= 8 THEN h - 8
            ELSE h + 16
        END AS biz_hour_seq
    FROM (
        SELECT 0 AS h UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
        UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
        UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
        UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
        UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
        UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
    ) t
),
cutoff_spine AS (
    SELECT
        c AS cutoff_hour,
        c - 8 AS cutoff_hour_seq
    FROM (
        SELECT 9 AS c UNION ALL SELECT 10 UNION ALL SELECT 11 UNION ALL SELECT 12
        UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15 UNION ALL SELECT 16
        UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL SELECT 20
        UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
    ) t
),
full_hour_grid AS (
    SELECT /*+ MAPJOIN(h) */
        s.shop_id,
        s.store_code,
        s.store_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        '${bizdate}' AS biz_date,
        h.biz_hour,
        h.biz_hour_seq,
        COALESCE(sales.sale_qty, 0.0) AS sale_qty
    FROM store_dish_spine s
    JOIN hour_seq_spine h
        ON 1 = 1
    LEFT JOIN argo_2_dev.dwd_jxc_dish_hour_sales_di sales
        ON s.store_code = sales.store_code
       AND s.dish_unicode = sales.dish_unicode
       AND sales.biz_hour = h.biz_hour
       AND sales.ds = '${bizdate}'
),
covariate_grid AS (
    SELECT
        store_code,
        biz_hour,
        biz_hour_seq,
        weather_code,
        air_temperature,
        hour_sin,
        hour_cos,
        is_lunch_peak,
        is_dinner_peak,
        date_attribute,
        is_holiday,
        is_weekend
    FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
    WHERE ds = '${bizdate}'
),
sample_hour AS (
    SELECT /*+ MAPJOIN(c) */
        g.shop_id,
        g.store_code,
        g.store_name,
        g.dish_code,
        g.dish_unicode,
        g.dish_name,
        g.biz_date,
        c.cutoff_hour,
        c.cutoff_hour_seq,
        g.biz_hour,
        g.biz_hour_seq,
        g.sale_qty,
        CASE
            WHEN g.biz_hour_seq < c.cutoff_hour_seq THEN 'input'
            ELSE 'output'
        END AS window_type,
        cov.weather_code,
        cov.air_temperature,
        cov.hour_sin,
        cov.hour_cos,
        cov.is_lunch_peak,
        cov.is_dinner_peak,
        cov.date_attribute,
        cov.is_holiday,
        cov.is_weekend
    FROM full_hour_grid g
    JOIN cutoff_spine c
        ON 1 = 1
    LEFT JOIN covariate_grid cov
        ON g.store_code = cov.store_code
       AND g.biz_hour = cov.biz_hour
),
input_agg AS (
    SELECT
        shop_id,
        store_code,
        store_name,
        dish_code,
        dish_unicode,
        dish_name,
        biz_date,
        cutoff_hour,
        cutoff_hour_seq,
        COUNT(1) AS input_len,
        SUM(sale_qty) AS input_sale_qty_sum,
        WM_CONCAT(',', CAST(biz_hour AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS input_hours,
        WM_CONCAT(',', CAST(sale_qty AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS input_sale_qty,
        MAX(date_attribute) AS date_attribute,
        MAX(is_holiday) AS is_holiday,
        MAX(is_weekend) AS is_weekend
    FROM sample_hour
    WHERE window_type = 'input'
    GROUP BY
        shop_id,
        store_code,
        store_name,
        dish_code,
        dish_unicode,
        dish_name,
        biz_date,
        cutoff_hour,
        cutoff_hour_seq
),
output_agg AS (
    SELECT
        shop_id,
        store_code,
        dish_unicode,
        cutoff_hour,
        COUNT(1) AS output_len,
        SUM(sale_qty) AS output_sale_qty_sum,
        WM_CONCAT(',', CAST(biz_hour AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS output_hours,
        WM_CONCAT(',', CAST(sale_qty AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS output_sale_qty,
        WM_CONCAT(',', NVL(weather_code, '')) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_weather_code,
        WM_CONCAT(',', NVL(air_temperature, '')) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_air_temperature,
        WM_CONCAT(',', CAST(hour_sin AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_hour_sin,
        WM_CONCAT(',', CAST(hour_cos AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_hour_cos,
        WM_CONCAT(',', CAST(is_lunch_peak AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_is_lunch_peak,
        WM_CONCAT(',', CAST(is_dinner_peak AS STRING)) WITHIN GROUP (ORDER BY biz_hour_seq) AS future_is_dinner_peak
    FROM sample_hour
    WHERE window_type = 'output'
    GROUP BY
        shop_id,
        store_code,
        dish_unicode,
        cutoff_hour
)
SELECT
    i.shop_id,
    i.store_code,
    i.store_name,
    i.dish_code,
    i.dish_unicode,
    i.dish_name,
    i.biz_date,
    i.cutoff_hour,
    i.cutoff_hour_seq,
    i.input_len,
    o.output_len,
    i.input_hours,
    i.input_sale_qty,
    o.output_hours,
    o.output_sale_qty,
    i.input_sale_qty_sum,
    o.output_sale_qty_sum,
    o.future_weather_code,
    o.future_air_temperature,
    o.future_hour_sin,
    o.future_hour_cos,
    o.future_is_lunch_peak,
    o.future_is_dinner_peak,
    i.date_attribute,
    i.is_holiday,
    i.is_weekend,
    GETDATE() AS etl_time
FROM input_agg i
INNER JOIN output_agg o
    ON i.shop_id = o.shop_id
   AND i.store_code = o.store_code
   AND i.dish_unicode = o.dish_unicode
   AND i.cutoff_hour = o.cutoff_hour
;
