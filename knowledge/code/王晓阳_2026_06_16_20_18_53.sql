--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 训练样本宽表（cutoff 全量样本）
-- 源表:
--   argo_2_dev.dwd_jxc_dish_hour_sales_di
--   argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
-- 调度参数: ${bizdate} = 业务日 yyyymmdd
-- 时间轴: 业务日 [D 08:00, D+1 08:00)，共 24 个 biz_hour_seq (8->0 ... 7->23)
-- cutoff: 9~23（输入 [8, cutoff)，输出 [cutoff, 次日8)）
-- 示例 cutoff_hour=14:
--   输入 8~13 点 (6步)  输出 14~23,0~7 点 (18步)
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

-- =============================================================================
-- DDL（Step 1：先单独执行建表）
-- =============================================================================
DROP TABLE IF EXISTS argo_2_dev.dws_dish_seq2seq_train_sample_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dws_dish_seq2seq_train_sample_di (
    shop_id                     STRING   COMMENT 'POS门店ID',
    store_code                  STRING   COMMENT '门店编码',
    store_name                  STRING   COMMENT '门店名称',
    dish_code                   STRING   COMMENT '菜品编码',
    dish_unicode                STRING   COMMENT '菜品唯一编码',
    dish_name                   STRING   COMMENT '菜品名称',
    biz_date                    STRING   COMMENT '业务日yyyymmdd',
    cutoff_hour                 BIGINT   COMMENT '截断自然小时(9~23)',
    cutoff_hour_seq             BIGINT   COMMENT '截断业务序( cutoff_hour-8 )',
    input_len                   BIGINT   COMMENT '输入序列长度',
    output_len                  BIGINT   COMMENT '输出序列长度',
    input_hours                 STRING   COMMENT '输入窗口自然小时,逗号分隔,按biz_hour_seq排序',
    input_sale_qty              STRING   COMMENT '输入窗口小时销量,逗号分隔',
    output_hours                STRING   COMMENT '输出窗口自然小时,逗号分隔',
    output_sale_qty             STRING   COMMENT '输出窗口小时销量(label),逗号分隔',
    input_sale_qty_sum          DOUBLE   COMMENT '输入窗口销量合计',
    output_sale_qty_sum         DOUBLE   COMMENT '输出窗口销量合计(label合计)',
    future_weather_code         STRING   COMMENT '输出窗口逐小时天气编码,逗号分隔',
    future_air_temperature      STRING   COMMENT '输出窗口逐小时气温,逗号分隔',
    future_hour_sin             STRING   COMMENT '输出窗口逐小时sin编码,逗号分隔',
    future_hour_cos             STRING   COMMENT '输出窗口逐小时cos编码,逗号分隔',
    future_is_lunch_peak        STRING   COMMENT '输出窗口午高峰标志,逗号分隔',
    future_is_dinner_peak       STRING   COMMENT '输出窗口晚高峰标志,逗号分隔',
    date_attribute              STRING   COMMENT '业务日高低峰属性',
    is_holiday                  BIGINT   COMMENT '是否节假日',
    is_weekend                  BIGINT   COMMENT '是否周末',
    etl_time                    DATETIME COMMENT '写入时间'
)
COMMENT 'Seq2Seq/TFT训练样本(cutoff全量,MVP不含历史画像)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='菜品小时销量Seq2Seq训练样本')
LIFECYCLE 365
;

-- =============================================================================
-- INSERT（Step 2：${bizdate} 手工替换为 yyyymmdd）
-- =============================================================================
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
        CONCAT_WS(',', COLLECT_LIST(CAST(biz_hour AS STRING))) AS input_hours,
        CONCAT_WS(',', COLLECT_LIST(CAST(sale_qty AS STRING))) AS input_sale_qty,
        MAX(date_attribute) AS date_attribute,
        MAX(is_holiday) AS is_holiday,
        MAX(is_weekend) AS is_weekend
    FROM (
        SELECT *
        FROM sample_hour
        WHERE window_type = 'input'
        DISTRIBUTE BY shop_id, store_code, dish_unicode, cutoff_hour
        SORT BY shop_id, store_code, dish_unicode, cutoff_hour, biz_hour_seq
    ) t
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
        CONCAT_WS(',', COLLECT_LIST(CAST(biz_hour AS STRING))) AS output_hours,
        CONCAT_WS(',', COLLECT_LIST(CAST(sale_qty AS STRING))) AS output_sale_qty,
        CONCAT_WS(',', COLLECT_LIST(NVL(weather_code, ''))) AS future_weather_code,
        CONCAT_WS(',', COLLECT_LIST(NVL(air_temperature, ''))) AS future_air_temperature,
        CONCAT_WS(',', COLLECT_LIST(CAST(hour_sin AS STRING))) AS future_hour_sin,
        CONCAT_WS(',', COLLECT_LIST(CAST(hour_cos AS STRING))) AS future_hour_cos,
        CONCAT_WS(',', COLLECT_LIST(CAST(is_lunch_peak AS STRING))) AS future_is_lunch_peak,
        CONCAT_WS(',', COLLECT_LIST(CAST(is_dinner_peak AS STRING))) AS future_is_dinner_peak
    FROM (
        SELECT *
        FROM sample_hour
        WHERE window_type = 'output'
        DISTRIBUTE BY shop_id, store_code, dish_unicode, cutoff_hour
        SORT BY shop_id, store_code, dish_unicode, cutoff_hour, biz_hour_seq
    ) t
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

-- =============================================================================
-- 验证 SQL（手工执行，必须带 ds 分区）
-- =============================================================================
-- -- 1) 样本量与 cutoff 分布
SELECT
    cutoff_hour,
    COUNT(1) AS sample_cnt,
    ROUND(AVG(input_len), 2) AS avg_input_len,
    ROUND(AVG(output_len), 2) AS avg_output_len
FROM argo_2_dev.dws_dish_seq2seq_train_sample_di
WHERE ds = '20260611'
GROUP BY cutoff_hour
ORDER BY cutoff_hour;
--
-- -- 2) 校验 cutoff=14 时 input_len=6, output_len=18
-- SELECT
--     cutoff_hour,
--     input_len,
--     output_len,
--     COUNT(1) AS cnt
-- FROM argo_2_dev.dws_dish_seq2seq_train_sample_di
-- WHERE ds = '20260611' AND cutoff_hour = 14
-- GROUP BY cutoff_hour, input_len, output_len;
--
-- -- 3) 抽查一条样本
SELECT
    store_code,
    dish_unicode,
    cutoff_hour,
    input_hours,
    input_sale_qty,
    output_hours,
    output_sale_qty,
    future_weather_code
FROM argo_2_dev.dws_dish_seq2seq_train_sample_di
WHERE ds = '20260611'
LIMIT 5;


