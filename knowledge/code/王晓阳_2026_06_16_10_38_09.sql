--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 逐小时未来已知协变量（门店粒度）
-- 源表:
--   alg_prd.dim_date_holiday_feat
--   argo_2.src_ieos_marketing_calendar_df
--   argo_2.future_weather_dish_forecast_di
-- 调度参数: ${bizdate} = 业务日 yyyymmdd
-- 说明:
--   - 门店×业务日×自然小时 24 行
--   - 天气按小时切分: [8,18) 用白天天气, 其余用夜间天气
--   - date_attribute: 1高峰 2低峰(与营销日历一致)
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

-- =============================================================================
-- DDL（临时查询 Step 1：先单独执行本段建表）
-- =============================================================================
DROP TABLE IF EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di (
    store_code              STRING  COMMENT '门店编码',
    store_name              STRING  COMMENT '门店名称',
    biz_date                STRING  COMMENT '业务日yyyymmdd',
    biz_hour                BIGINT  COMMENT '自然小时0~23',
    biz_hour_seq            BIGINT  COMMENT '业务日内小时序号:8->0,...,7->23',
    order_ds                STRING  COMMENT '该小时所属自然日yyyymmdd',
    day_of_week             BIGINT  COMMENT '星期(1~7)',
    is_solar_term           BIGINT  COMMENT '是否节气',
    is_working_day          BIGINT  COMMENT '是否工作日',
    holiday_type            BIGINT  COMMENT '节假日类型',
    other_holiday_type      BIGINT  COMMENT '其他节假日类型',
    is_holiday              BIGINT  COMMENT '是否节假日',
    is_weekend              BIGINT  COMMENT '是否周末',
    is_makeup_workday       BIGINT  COMMENT '是否调休上班',
    days_to_holiday         BIGINT  COMMENT '距下个节假日天数',
    days_after_holiday      BIGINT  COMMENT '距上个节假日天数',
    is_holiday_lead_1       BIGINT  COMMENT '是否节前1天',
    is_holiday_lead_3       BIGINT  COMMENT '是否节前3天内',
    is_holiday_lead_7       BIGINT  COMMENT '是否节前7天内',
    is_holiday_lag_1        BIGINT  COMMENT '是否节后1天',
    is_holiday_lag_3        BIGINT  COMMENT '是否节后3天内',
    is_holiday_lag_7        BIGINT  COMMENT '是否节后7天内',
    holiday_span_day_idx    BIGINT  COMMENT '连休第几天',
    holiday_span_days       BIGINT  COMMENT '连休总天数',
    date_attribute          STRING  COMMENT '日期属性:1高峰2低峰',
    festival_holiday        STRING  COMMENT '节日名称',
    festival_holiday_num    BIGINT  COMMENT '节日序号',
    rest_day_status         BIGINT  COMMENT '休息日状态',
    sales_blacklist         BIGINT  COMMENT '销售黑名单标记',
    areacode                STRING  COMMENT '区域编码',
    weather_code            STRING  COMMENT '按小时选取的天气编码',
    air_temperature         STRING  COMMENT '按小时选取的气温',
    day_weather_code        STRING  COMMENT '白天天气编码',
    day_air_temperature     STRING  COMMENT '白天气温',
    night_weather_code      STRING  COMMENT '夜间天气编码',
    night_air_temperature   STRING  COMMENT '夜间气温',
    hour_sin                DOUBLE  COMMENT '小时正弦编码',
    hour_cos                DOUBLE  COMMENT '小时余弦编码',
    is_lunch_peak           BIGINT  COMMENT '是否午高峰(11~13)',
    is_dinner_peak          BIGINT  COMMENT '是否晚高峰(17~20)',
    is_after_midnight       BIGINT  COMMENT '是否跨日清晨段(0~7)',
    etl_time                DATETIME COMMENT '写入时间'
)
COMMENT 'Seq2Seq/TFT逐小时未来已知协变量(门店粒度)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='Seq2Seq小时协变量表')
LIFECYCLE 365
;

-- =============================================================================
-- INSERT（Step 2：建表后执行，${bizdate} 手工替换为 yyyymmdd）
-- =============================================================================
INSERT OVERWRITE TABLE argo_2_dev.dwd_dish_seq2seq_hour_covariate_di PARTITION (ds = '${bizdate}')
WITH
valid_store AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        a.store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df a
    INNER JOIN argo_2.src_argo_mid_store_df b
        ON a.store_name = b.store_name
    WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
),
hour_spine AS (
    SELECT
        vs.store_code,
        vs.store_name,
        '${bizdate}' AS biz_date,
        h.biz_hour,
        CASE
            WHEN h.biz_hour >= 8 THEN h.biz_hour - 8
            ELSE h.biz_hour + 16
        END AS biz_hour_seq,
        CASE
            WHEN h.biz_hour < 8 THEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
            ELSE '${bizdate}'
        END AS order_ds
    FROM valid_store vs
    LATERAL VIEW EXPLODE(ARRAY(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23)) h AS biz_hour
),
holiday_feat AS (
    SELECT
        date_key,
        DAYOFWEEK(TO_DATE(dt, 'yyyy-mm-dd')) AS day_of_week,
        CAST(is_solar_term AS BIGINT) AS is_solar_term,
        CAST(is_working_day AS BIGINT) AS is_working_day,
        CAST(holiday_type AS BIGINT) AS holiday_type,
        CAST(other_holiday_type AS BIGINT) AS other_holiday_type,
        CAST(is_holiday AS BIGINT) AS is_holiday,
        CAST(is_weekend AS BIGINT) AS is_weekend,
        CAST(is_makeup_workday AS BIGINT) AS is_makeup_workday,
        CAST(days_to_holiday AS BIGINT) AS days_to_holiday,
        CAST(days_after_holiday AS BIGINT) AS days_after_holiday,
        CAST(is_holiday_lead_1 AS BIGINT) AS is_holiday_lead_1,
        CAST(is_holiday_lead_3 AS BIGINT) AS is_holiday_lead_3,
        CAST(is_holiday_lead_7 AS BIGINT) AS is_holiday_lead_7,
        CAST(is_holiday_lag_1 AS BIGINT) AS is_holiday_lag_1,
        CAST(is_holiday_lag_3 AS BIGINT) AS is_holiday_lag_3,
        CAST(is_holiday_lag_7 AS BIGINT) AS is_holiday_lag_7,
        CAST(holiday_span_day_idx AS BIGINT) AS holiday_span_day_idx,
        CAST(holiday_span_days AS BIGINT) AS holiday_span_days
    FROM alg_prd.dim_date_holiday_feat
),
marketing_calendar AS (
    SELECT
        TO_CHAR(use_date, 'yyyymmdd') AS use_date,
        CAST(week_day AS BIGINT) AS week_day,
        date_attribute,
        festival_holiday,
        CAST(festival_holiday_num AS BIGINT) AS festival_holiday_num,
        CAST(rest_day_status AS BIGINT) AS rest_day_status,
        CAST(sales_blacklist AS BIGINT) AS sales_blacklist
    FROM argo_2.src_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.src_ieos_marketing_calendar_df')
),
weather_feat AS (
    SELECT
        store_code,
        areacode,
        ds AS weather_date,
        day_weather_code,
        day_air_temperature,
        night_weather_code,
        night_air_temperature
    FROM argo_2.future_weather_dish_forecast_di
    WHERE dss = MAX_PT('argo_2.future_weather_dish_forecast_di')
),
joined AS (
    SELECT
        h.store_code,
        h.store_name,
        h.biz_date,
        h.biz_hour,
        h.biz_hour_seq,
        h.order_ds,
        COALESCE(hf.day_of_week, mc.week_day, DAYOFWEEK(TO_DATE(h.biz_date, 'yyyymmdd'))) AS day_of_week,
        NVL(hf.is_solar_term, 0) AS is_solar_term,
        NVL(hf.is_working_day, 0) AS is_working_day,
        NVL(hf.holiday_type, 0) AS holiday_type,
        NVL(hf.other_holiday_type, 0) AS other_holiday_type,
        NVL(hf.is_holiday, 0) AS is_holiday,
        NVL(hf.is_weekend, 0) AS is_weekend,
        NVL(hf.is_makeup_workday, 0) AS is_makeup_workday,
        NVL(hf.days_to_holiday, 0) AS days_to_holiday,
        NVL(hf.days_after_holiday, 0) AS days_after_holiday,
        NVL(hf.is_holiday_lead_1, 0) AS is_holiday_lead_1,
        NVL(hf.is_holiday_lead_3, 0) AS is_holiday_lead_3,
        NVL(hf.is_holiday_lead_7, 0) AS is_holiday_lead_7,
        NVL(hf.is_holiday_lag_1, 0) AS is_holiday_lag_1,
        NVL(hf.is_holiday_lag_3, 0) AS is_holiday_lag_3,
        NVL(hf.is_holiday_lag_7, 0) AS is_holiday_lag_7,
        hf.holiday_span_day_idx,
        hf.holiday_span_days,
        mc.date_attribute,
        mc.festival_holiday,
        NVL(mc.festival_holiday_num, 0) AS festival_holiday_num,
        NVL(mc.rest_day_status, 0) AS rest_day_status,
        NVL(mc.sales_blacklist, 0) AS sales_blacklist,
        w.areacode,
        w.day_weather_code,
        w.day_air_temperature,
        w.night_weather_code,
        w.night_air_temperature,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN w.day_weather_code
            ELSE w.night_weather_code
        END AS weather_code,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN w.day_air_temperature
            ELSE w.night_air_temperature
        END AS air_temperature
    FROM hour_spine h
    LEFT JOIN holiday_feat hf
        ON h.biz_date = hf.date_key
    LEFT JOIN marketing_calendar mc
        ON h.biz_date = mc.use_date
    LEFT JOIN weather_feat w
        ON h.store_code = w.store_code
       AND h.order_ds = w.weather_date
)
SELECT
    store_code,
    store_name,
    biz_date,
    biz_hour,
    biz_hour_seq,
    order_ds,
    day_of_week,
    is_solar_term,
    is_working_day,
    holiday_type,
    other_holiday_type,
    is_holiday,
    is_weekend,
    is_makeup_workday,
    days_to_holiday,
    days_after_holiday,
    is_holiday_lead_1,
    is_holiday_lead_3,
    is_holiday_lead_7,
    is_holiday_lag_1,
    is_holiday_lag_3,
    is_holiday_lag_7,
    holiday_span_day_idx,
    holiday_span_days,
    date_attribute,
    festival_holiday,
    festival_holiday_num,
    rest_day_status,
    sales_blacklist,
    areacode,
    weather_code,
    air_temperature,
    day_weather_code,
    day_air_temperature,
    night_weather_code,
    night_air_temperature,
    SIN(2 * PI() * biz_hour_seq / 24.0) AS hour_sin,
    COS(2 * PI() * biz_hour_seq / 24.0) AS hour_cos,
    IF(biz_hour BETWEEN 11 AND 13, 1, 0) AS is_lunch_peak,
    IF(biz_hour BETWEEN 17 AND 20, 1, 0) AS is_dinner_peak,
    IF(biz_hour < 8, 1, 0) AS is_after_midnight,
    GETDATE() AS etl_time
FROM joined
;

-- =============================================================================
-- 验证 SQL（手工执行）
-- =============================================================================
-- -- 1) 每店每天应固定 24 行
SELECT store_code, biz_date, COUNT(1) AS hour_row_cnt
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
WHERE ds = '20260611'
GROUP BY store_code, biz_date
HAVING COUNT(1) <> 24
LIMIT 20;
--
-- -- 2) 日历/高低峰是否挂上
SELECT
    biz_date,
    MAX(date_attribute) AS date_attribute,
    MAX(is_holiday) AS is_holiday,
    MAX(festival_holiday) AS festival_holiday
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
WHERE ds = '${bizdate}'
GROUP BY biz_date;
--
-- -- 3) 天气按小时切换是否正确
SELECT biz_hour, weather_code, air_temperature, day_weather_code, night_weather_code
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
WHERE ds = '${bizdate}'
  AND store_code = '100644'
ORDER BY biz_hour;

SELECT *
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
where ds=20260611;



--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 逐小时未来已知协变量（门店粒度）
-- 源表:
--   alg_prd.dim_date_holiday_feat
--   argo_2.src_ieos_marketing_calendar_df
--   argo_2.future_weather_dish_forecast_di
-- 调度参数: ${bizdate} = 业务日 yyyymmdd
-- 说明:
--   - 门店×业务日×自然小时 24 行
--   - 天气按小时切分: [8,18) 用白天天气, 其余用夜间天气
--   - date_attribute: 1高峰 2低峰(与营销日历一致)
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

-- =============================================================================
-- DDL（临时查询 Step 1：先单独执行本段建表）
-- =============================================================================
DROP TABLE IF EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di (
    store_code              STRING  COMMENT '门店编码',
    store_name              STRING  COMMENT '门店名称',
    biz_date                STRING  COMMENT '业务日yyyymmdd',
    biz_hour                BIGINT  COMMENT '自然小时0~23',
    biz_hour_seq            BIGINT  COMMENT '业务日内小时序号:8->0,...,7->23',
    order_ds                STRING  COMMENT '该小时所属自然日yyyymmdd',
    day_of_week             BIGINT  COMMENT '星期(1~7)',
    is_solar_term           BIGINT  COMMENT '是否节气',
    is_working_day          BIGINT  COMMENT '是否工作日',
    holiday_type            BIGINT  COMMENT '节假日类型',
    other_holiday_type      BIGINT  COMMENT '其他节假日类型',
    is_holiday              BIGINT  COMMENT '是否节假日',
    is_weekend              BIGINT  COMMENT '是否周末',
    is_makeup_workday       BIGINT  COMMENT '是否调休上班',
    days_to_holiday         BIGINT  COMMENT '距下个节假日天数',
    days_after_holiday      BIGINT  COMMENT '距上个节假日天数',
    is_holiday_lead_1       BIGINT  COMMENT '是否节前1天',
    is_holiday_lead_3       BIGINT  COMMENT '是否节前3天内',
    is_holiday_lead_7       BIGINT  COMMENT '是否节前7天内',
    is_holiday_lag_1        BIGINT  COMMENT '是否节后1天',
    is_holiday_lag_3        BIGINT  COMMENT '是否节后3天内',
    is_holiday_lag_7        BIGINT  COMMENT '是否节后7天内',
    holiday_span_day_idx    BIGINT  COMMENT '连休第几天',
    holiday_span_days       BIGINT  COMMENT '连休总天数',
    date_attribute          STRING  COMMENT '日期属性:1高峰2低峰',
    festival_holiday        STRING  COMMENT '节日名称',
    festival_holiday_num    BIGINT  COMMENT '节日序号',
    rest_day_status         BIGINT  COMMENT '休息日状态',
    sales_blacklist         BIGINT  COMMENT '销售黑名单标记',
    areacode                STRING  COMMENT '区域编码',
    weather_code            STRING  COMMENT '按小时选取的天气编码',
    air_temperature         STRING  COMMENT '按小时选取的气温',
    day_weather_code        STRING  COMMENT '白天天气编码',
    day_air_temperature     STRING  COMMENT '白天气温',
    night_weather_code      STRING  COMMENT '夜间天气编码',
    night_air_temperature   STRING  COMMENT '夜间气温',
    hour_sin                DOUBLE  COMMENT '小时正弦编码',
    hour_cos                DOUBLE  COMMENT '小时余弦编码',
    is_lunch_peak           BIGINT  COMMENT '是否午高峰(11~13)',
    is_dinner_peak          BIGINT  COMMENT '是否晚高峰(17~20)',
    is_after_midnight       BIGINT  COMMENT '是否跨日清晨段(0~7)',
    etl_time                DATETIME COMMENT '写入时间'
)
COMMENT 'Seq2Seq/TFT逐小时未来已知协变量(门店粒度)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='Seq2Seq小时协变量表')
LIFECYCLE 365
;

-- =============================================================================
-- INSERT（Step 2：建表后执行，${bizdate} 手工替换为 yyyymmdd）
-- =============================================================================
INSERT OVERWRITE TABLE argo_2_dev.dwd_dish_seq2seq_hour_covariate_di PARTITION (ds = '${bizdate}')
WITH
valid_store AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        a.store_name,
        a.city_code,
        a.prov_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df a
    INNER JOIN argo_2.src_argo_mid_store_df b
        ON a.store_name = b.store_name
    WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
),
hour_spine AS (
    SELECT
        vs.store_code,
        vs.store_name,
        '${bizdate}' AS biz_date,
        h.biz_hour,
        CASE
            WHEN h.biz_hour >= 8 THEN h.biz_hour - 8
            ELSE h.biz_hour + 16
        END AS biz_hour_seq,
        CASE
            WHEN h.biz_hour < 8 THEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
            ELSE '${bizdate}'
        END AS order_ds
    FROM valid_store vs
    LATERAL VIEW EXPLODE(ARRAY(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23)) h AS biz_hour
),
holiday_feat AS (
    SELECT
        date_key,
        DAYOFWEEK(TO_DATE(dt, 'yyyy-mm-dd')) AS day_of_week,
        CAST(is_solar_term AS BIGINT) AS is_solar_term,
        CAST(is_working_day AS BIGINT) AS is_working_day,
        CAST(holiday_type AS BIGINT) AS holiday_type,
        CAST(other_holiday_type AS BIGINT) AS other_holiday_type,
        CAST(is_holiday AS BIGINT) AS is_holiday,
        CAST(is_weekend AS BIGINT) AS is_weekend,
        CAST(is_makeup_workday AS BIGINT) AS is_makeup_workday,
        CAST(days_to_holiday AS BIGINT) AS days_to_holiday,
        CAST(days_after_holiday AS BIGINT) AS days_after_holiday,
        CAST(is_holiday_lead_1 AS BIGINT) AS is_holiday_lead_1,
        CAST(is_holiday_lead_3 AS BIGINT) AS is_holiday_lead_3,
        CAST(is_holiday_lead_7 AS BIGINT) AS is_holiday_lead_7,
        CAST(is_holiday_lag_1 AS BIGINT) AS is_holiday_lag_1,
        CAST(is_holiday_lag_3 AS BIGINT) AS is_holiday_lag_3,
        CAST(is_holiday_lag_7 AS BIGINT) AS is_holiday_lag_7,
        CAST(holiday_span_day_idx AS BIGINT) AS holiday_span_day_idx,
        CAST(holiday_span_days AS BIGINT) AS holiday_span_days
    FROM alg_prd.dim_date_holiday_feat
),
marketing_calendar AS (
    SELECT
        TO_CHAR(use_date, 'yyyymmdd') AS use_date,
        CAST(week_day AS BIGINT) AS week_day,
        date_attribute,
        festival_holiday,
        CAST(festival_holiday_num AS BIGINT) AS festival_holiday_num,
        CAST(rest_day_status AS BIGINT) AS rest_day_status,
        CAST(sales_blacklist AS BIGINT) AS sales_blacklist
    FROM argo_2.src_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.src_ieos_marketing_calendar_df')
),
weather_feat AS (
    SELECT
        store_code,
        areacode,
        ds AS weather_date,
        day_weather_code,
        day_air_temperature,
        night_weather_code,
        night_air_temperature
    FROM argo_2.future_weather_dish_forecast_di
    WHERE dss = MAX_PT('argo_2.future_weather_dish_forecast_di')
),
weather_area_mode AS (
    -- 以区域areacode聚合出“兜底天气”，用于补齐少量门店缺天气的情况
    -- 规则：
    --   1) 天气编码：取该区域该日出现频次最高的编码（并列取字典序更大的）
    --   2) 气温：取该区域该日的均值（四舍五入到整数）再转回 STRING
    WITH
    day_weather_cnt AS (
        SELECT
            areacode,
            weather_date,
            day_weather_code,
            COUNT(1) AS cnt
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY areacode, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT
            areacode,
            weather_date,
            night_weather_code,
            COUNT(1) AS cnt
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY areacode, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT areacode, weather_date, day_weather_code
        FROM (
            SELECT
                areacode,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY areacode, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT areacode, weather_date, night_weather_code
        FROM (
            SELECT
                areacode,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY areacode, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            areacode,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY areacode, weather_date
    )
    SELECT
        t.areacode,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.areacode = d.areacode AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.areacode = n.areacode AND t.weather_date = n.weather_date
),
weather_city_mode AS (
    -- city_code 兜底：把天气表的 areacode 归一到市码（前4位 + '00'）
    WITH weather_city_feat AS (
        SELECT
            CONCAT(SUBSTR(areacode, 1, 4), '00') AS city_code,
            weather_date,
            day_weather_code,
            day_air_temperature,
            night_weather_code,
            night_air_temperature
        FROM weather_feat
        WHERE areacode RLIKE '^[0-9]{6}$'
    ),
    day_weather_cnt AS (
        SELECT city_code, weather_date, day_weather_code, COUNT(1) AS cnt
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY city_code, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT city_code, weather_date, night_weather_code, COUNT(1) AS cnt
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY city_code, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT city_code, weather_date, day_weather_code
        FROM (
            SELECT
                city_code,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY city_code, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT city_code, weather_date, night_weather_code
        FROM (
            SELECT
                city_code,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY city_code, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            city_code,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY city_code, weather_date
    )
    SELECT
        t.city_code,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.city_code = d.city_code AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.city_code = n.city_code AND t.weather_date = n.weather_date
),
weather_prov_mode AS (
    -- prov_code 兜底：把天气表的 areacode 归一到省码（前2位 + '0000'）
    WITH weather_prov_feat AS (
        SELECT
            CONCAT(SUBSTR(areacode, 1, 2), '0000') AS prov_code,
            weather_date,
            day_weather_code,
            day_air_temperature,
            night_weather_code,
            night_air_temperature
        FROM weather_feat
        WHERE areacode RLIKE '^[0-9]{6}$'
    ),
    day_weather_cnt AS (
        SELECT prov_code, weather_date, day_weather_code, COUNT(1) AS cnt
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY prov_code, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT prov_code, weather_date, night_weather_code, COUNT(1) AS cnt
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY prov_code, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT prov_code, weather_date, day_weather_code
        FROM (
            SELECT
                prov_code,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY prov_code, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT prov_code, weather_date, night_weather_code
        FROM (
            SELECT
                prov_code,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY prov_code, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            prov_code,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY prov_code, weather_date
    )
    SELECT
        t.prov_code,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.prov_code = d.prov_code AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.prov_code = n.prov_code AND t.weather_date = n.weather_date
),
joined AS (
    SELECT
        h.store_code,
        h.store_name,
        h.biz_date,
        h.biz_hour,
        h.biz_hour_seq,
        h.order_ds,
        COALESCE(hf.day_of_week, mc.week_day, DAYOFWEEK(TO_DATE(h.biz_date, 'yyyymmdd'))) AS day_of_week,
        NVL(hf.is_solar_term, 0) AS is_solar_term,
        NVL(hf.is_working_day, 0) AS is_working_day,
        NVL(hf.holiday_type, 0) AS holiday_type,
        NVL(hf.other_holiday_type, 0) AS other_holiday_type,
        NVL(hf.is_holiday, 0) AS is_holiday,
        NVL(hf.is_weekend, 0) AS is_weekend,
        NVL(hf.is_makeup_workday, 0) AS is_makeup_workday,
        NVL(hf.days_to_holiday, 0) AS days_to_holiday,
        NVL(hf.days_after_holiday, 0) AS days_after_holiday,
        NVL(hf.is_holiday_lead_1, 0) AS is_holiday_lead_1,
        NVL(hf.is_holiday_lead_3, 0) AS is_holiday_lead_3,
        NVL(hf.is_holiday_lead_7, 0) AS is_holiday_lead_7,
        NVL(hf.is_holiday_lag_1, 0) AS is_holiday_lag_1,
        NVL(hf.is_holiday_lag_3, 0) AS is_holiday_lag_3,
        NVL(hf.is_holiday_lag_7, 0) AS is_holiday_lag_7,
        hf.holiday_span_day_idx,
        hf.holiday_span_days,
        mc.date_attribute,
        mc.festival_holiday,
        NVL(mc.festival_holiday_num, 0) AS festival_holiday_num,
        NVL(mc.rest_day_status, 0) AS rest_day_status,
        NVL(mc.sales_blacklist, 0) AS sales_blacklist,
        COALESCE(w.areacode, vs.city_code, vs.prov_code) AS areacode,
        COALESCE(w.day_weather_code, wa.day_weather_code, wc.day_weather_code, wp.day_weather_code) AS day_weather_code,
        COALESCE(w.day_air_temperature, wa.day_air_temperature, wc.day_air_temperature, wp.day_air_temperature) AS day_air_temperature,
        COALESCE(w.night_weather_code, wa.night_weather_code, wc.night_weather_code, wp.night_weather_code) AS night_weather_code,
        COALESCE(w.night_air_temperature, wa.night_air_temperature, wc.night_air_temperature, wp.night_air_temperature) AS night_air_temperature,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN COALESCE(w.day_weather_code, wa.day_weather_code, wc.day_weather_code, wp.day_weather_code)
            ELSE COALESCE(w.night_weather_code, wa.night_weather_code, wc.night_weather_code, wp.night_weather_code)
        END AS weather_code,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN COALESCE(w.day_air_temperature, wa.day_air_temperature, wc.day_air_temperature, wp.day_air_temperature)
            ELSE COALESCE(w.night_air_temperature, wa.night_air_temperature, wc.night_air_temperature, wp.night_air_temperature)
        END AS air_temperature
    FROM hour_spine h
    LEFT JOIN valid_store vs
        ON h.store_code = vs.store_code
    LEFT JOIN holiday_feat hf
        ON h.biz_date = hf.date_key
    LEFT JOIN marketing_calendar mc
        ON h.biz_date = mc.use_date
    LEFT JOIN weather_feat w
        ON h.store_code = w.store_code
       AND h.order_ds = w.weather_date
    LEFT JOIN weather_area_mode wa
        ON wa.areacode = w.areacode
       AND wa.weather_date = h.order_ds
    LEFT JOIN weather_city_mode wc
        ON wc.city_code = vs.city_code
       AND wc.weather_date = h.order_ds
    LEFT JOIN weather_prov_mode wp
        ON wp.prov_code = vs.prov_code
       AND wp.weather_date = h.order_ds
)
SELECT
    store_code,
    store_name,
    biz_date,
    biz_hour,
    biz_hour_seq,
    order_ds,
    day_of_week,
    is_solar_term,
    is_working_day,
    holiday_type,
    other_holiday_type,
    is_holiday,
    is_weekend,
    is_makeup_workday,
    days_to_holiday,
    days_after_holiday,
    is_holiday_lead_1,
    is_holiday_lead_3,
    is_holiday_lead_7,
    is_holiday_lag_1,
    is_holiday_lag_3,
    is_holiday_lag_7,
    holiday_span_day_idx,
    holiday_span_days,
    date_attribute,
    festival_holiday,
    festival_holiday_num,
    rest_day_status,
    sales_blacklist,
    areacode,
    weather_code,
    air_temperature,
    day_weather_code,
    day_air_temperature,
    night_weather_code,
    night_air_temperature,
    SIN(2 * PI() * biz_hour_seq / 24.0) AS hour_sin,
    COS(2 * PI() * biz_hour_seq / 24.0) AS hour_cos,
    IF(biz_hour BETWEEN 11 AND 13, 1, 0) AS is_lunch_peak,
    IF(biz_hour BETWEEN 17 AND 20, 1, 0) AS is_dinner_peak,
    IF(biz_hour < 8, 1, 0) AS is_after_midnight,
    GETDATE() AS etl_time
FROM joined
;

-- =============================================================================
-- 验证 SQL（手工执行）
-- =============================================================================
-- -- 1) 每店每天应固定 24 行
-- SELECT store_code, biz_date, COUNT(1) AS hour_row_cnt
-- FROM argo_2.dwd_dish_seq2seq_hour_covariate_di
-- WHERE ds = '${bizdate}'
-- GROUP BY store_code, biz_date
-- HAVING COUNT(1) <> 24
-- LIMIT 20;
--
-- -- 2) 日历/高低峰是否挂上
-- SELECT
--     biz_date,
--     MAX(date_attribute) AS date_attribute,
--     MAX(is_holiday) AS is_holiday,
--     MAX(festival_holiday) AS festival_holiday
-- FROM argo_2.dwd_dish_seq2seq_hour_covariate_di
-- WHERE ds = '${bizdate}'
-- GROUP BY biz_date;
--
-- -- 3) 天气按小时切换是否正确
-- SELECT biz_hour, weather_code, air_temperature, day_weather_code, night_weather_code
-- FROM argo_2.dwd_dish_seq2seq_hour_covariate_di
-- WHERE ds = '${bizdate}'
--   AND store_code = '100644'
-- ORDER BY biz_hour;




--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 逐小时未来已知协变量（门店粒度）
-- 源表:
--   alg_prd.dim_date_holiday_feat
--   argo_2.src_ieos_marketing_calendar_df
--   argo_2.future_weather_dish_forecast_di
-- 调度参数: ${bizdate} = 业务日 yyyymmdd
-- 说明:
--   - 门店×业务日×自然小时 24 行
--   - 天气按小时切分: [8,18) 用白天天气, 其余用夜间天气
--   - date_attribute: 1高峰 2低峰(与营销日历一致)
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

-- =============================================================================
-- DDL（临时查询 Step 1：先单独执行本段建表）
-- =============================================================================
DROP TABLE IF EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_dish_seq2seq_hour_covariate_di (
    store_code              STRING  COMMENT '门店编码',
    store_name              STRING  COMMENT '门店名称',
    biz_date                STRING  COMMENT '业务日yyyymmdd',
    biz_hour                BIGINT  COMMENT '自然小时0~23',
    biz_hour_seq            BIGINT  COMMENT '业务日内小时序号:8->0,...,7->23',
    order_ds                STRING  COMMENT '该小时所属自然日yyyymmdd',
    day_of_week             BIGINT  COMMENT '星期(1~7)',
    is_solar_term           BIGINT  COMMENT '是否节气',
    is_working_day          BIGINT  COMMENT '是否工作日',
    holiday_type            BIGINT  COMMENT '节假日类型',
    other_holiday_type      BIGINT  COMMENT '其他节假日类型',
    is_holiday              BIGINT  COMMENT '是否节假日',
    is_weekend              BIGINT  COMMENT '是否周末',
    is_makeup_workday       BIGINT  COMMENT '是否调休上班',
    days_to_holiday         BIGINT  COMMENT '距下个节假日天数',
    days_after_holiday      BIGINT  COMMENT '距上个节假日天数',
    is_holiday_lead_1       BIGINT  COMMENT '是否节前1天',
    is_holiday_lead_3       BIGINT  COMMENT '是否节前3天内',
    is_holiday_lead_7       BIGINT  COMMENT '是否节前7天内',
    is_holiday_lag_1        BIGINT  COMMENT '是否节后1天',
    is_holiday_lag_3        BIGINT  COMMENT '是否节后3天内',
    is_holiday_lag_7        BIGINT  COMMENT '是否节后7天内',
    holiday_span_day_idx    BIGINT  COMMENT '连休第几天',
    holiday_span_days       BIGINT  COMMENT '连休总天数',
    date_attribute          STRING  COMMENT '日期属性:1高峰2低峰',
    festival_holiday        STRING  COMMENT '节日名称',
    festival_holiday_num    BIGINT  COMMENT '节日序号',
    rest_day_status         BIGINT  COMMENT '休息日状态',
    sales_blacklist         BIGINT  COMMENT '销售黑名单标记',
    areacode                STRING  COMMENT '区域编码',
    weather_code            STRING  COMMENT '按小时选取的天气编码',
    air_temperature         STRING  COMMENT '按小时选取的气温',
    day_weather_code        STRING  COMMENT '白天天气编码',
    day_air_temperature     STRING  COMMENT '白天气温',
    night_weather_code      STRING  COMMENT '夜间天气编码',
    night_air_temperature   STRING  COMMENT '夜间气温',
    hour_sin                DOUBLE  COMMENT '小时正弦编码',
    hour_cos                DOUBLE  COMMENT '小时余弦编码',
    is_lunch_peak           BIGINT  COMMENT '是否午高峰(11~13)',
    is_dinner_peak          BIGINT  COMMENT '是否晚高峰(17~20)',
    is_after_midnight       BIGINT  COMMENT '是否跨日清晨段(0~7)',
    etl_time                DATETIME COMMENT '写入时间'
)
COMMENT 'Seq2Seq/TFT逐小时未来已知协变量(门店粒度)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='Seq2Seq小时协变量表')
LIFECYCLE 365
;

-- =============================================================================
-- INSERT（Step 2：建表后执行，${bizdate} 手工替换为 yyyymmdd）
-- =============================================================================
INSERT OVERWRITE TABLE argo_2_dev.dwd_dish_seq2seq_hour_covariate_di PARTITION (ds = '${bizdate}')
WITH
valid_store AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        a.store_name,
        a.city_code,
        a.prov_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df a
    INNER JOIN argo_2.src_argo_mid_store_df b
        ON a.store_name = b.store_name
    WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
),
hour_spine AS (
    SELECT
        vs.store_code,
        vs.store_name,
        '${bizdate}' AS biz_date,
        h.biz_hour,
        CASE
            WHEN h.biz_hour >= 8 THEN h.biz_hour - 8
            ELSE h.biz_hour + 16
        END AS biz_hour_seq,
        CASE
            WHEN h.biz_hour < 8 THEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
            ELSE '${bizdate}'
        END AS order_ds
    FROM valid_store vs
    LATERAL VIEW EXPLODE(ARRAY(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23)) h AS biz_hour
),
holiday_feat AS (
    SELECT
        date_key,
        DAYOFWEEK(TO_DATE(dt, 'yyyy-mm-dd')) AS day_of_week,
        CAST(is_solar_term AS BIGINT) AS is_solar_term,
        CAST(is_working_day AS BIGINT) AS is_working_day,
        CAST(holiday_type AS BIGINT) AS holiday_type,
        CAST(other_holiday_type AS BIGINT) AS other_holiday_type,
        CAST(is_holiday AS BIGINT) AS is_holiday,
        CAST(is_weekend AS BIGINT) AS is_weekend,
        CAST(is_makeup_workday AS BIGINT) AS is_makeup_workday,
        CAST(days_to_holiday AS BIGINT) AS days_to_holiday,
        CAST(days_after_holiday AS BIGINT) AS days_after_holiday,
        CAST(is_holiday_lead_1 AS BIGINT) AS is_holiday_lead_1,
        CAST(is_holiday_lead_3 AS BIGINT) AS is_holiday_lead_3,
        CAST(is_holiday_lead_7 AS BIGINT) AS is_holiday_lead_7,
        CAST(is_holiday_lag_1 AS BIGINT) AS is_holiday_lag_1,
        CAST(is_holiday_lag_3 AS BIGINT) AS is_holiday_lag_3,
        CAST(is_holiday_lag_7 AS BIGINT) AS is_holiday_lag_7,
        CAST(holiday_span_day_idx AS BIGINT) AS holiday_span_day_idx,
        CAST(holiday_span_days AS BIGINT) AS holiday_span_days
    FROM alg_prd.dim_date_holiday_feat
),
marketing_calendar AS (
    SELECT
        TO_CHAR(use_date, 'yyyymmdd') AS use_date,
        CAST(week_day AS BIGINT) AS week_day,
        date_attribute,
        festival_holiday,
        CAST(festival_holiday_num AS BIGINT) AS festival_holiday_num,
        CAST(rest_day_status AS BIGINT) AS rest_day_status,
        CAST(sales_blacklist AS BIGINT) AS sales_blacklist
    FROM argo_2.src_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.src_ieos_marketing_calendar_df')
),
weather_feat AS (
    SELECT
        store_code,
        areacode,
        ds AS weather_date,
        day_weather_code,
        day_air_temperature,
        night_weather_code,
        night_air_temperature
    FROM argo_2.future_weather_dish_forecast_di
    WHERE dss = MAX_PT('argo_2.future_weather_dish_forecast_di')
),
weather_area_mode AS (
    -- 以区域areacode聚合出“兜底天气”，用于补齐少量门店缺天气的情况
    -- 规则：
    --   1) 天气编码：取该区域该日出现频次最高的编码（并列取字典序更大的）
    --   2) 气温：取该区域该日的均值（四舍五入到整数）再转回 STRING
    WITH
    day_weather_cnt AS (
        SELECT
            areacode,
            weather_date,
            day_weather_code,
            COUNT(1) AS cnt
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY areacode, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT
            areacode,
            weather_date,
            night_weather_code,
            COUNT(1) AS cnt
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY areacode, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT areacode, weather_date, day_weather_code
        FROM (
            SELECT
                areacode,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY areacode, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT areacode, weather_date, night_weather_code
        FROM (
            SELECT
                areacode,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY areacode, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            areacode,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_feat
        WHERE areacode IS NOT NULL AND areacode <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY areacode, weather_date
    )
    SELECT
        t.areacode,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.areacode = d.areacode AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.areacode = n.areacode AND t.weather_date = n.weather_date
),
weather_city_mode AS (
    -- city_code 兜底：把天气表的 areacode 归一到市码（前4位 + '00'）
    WITH weather_city_feat AS (
        SELECT
            CONCAT(SUBSTR(areacode, 1, 4), '00') AS city_code,
            weather_date,
            day_weather_code,
            day_air_temperature,
            night_weather_code,
            night_air_temperature
        FROM weather_feat
        WHERE areacode RLIKE '^[0-9]{6}$'
    ),
    day_weather_cnt AS (
        SELECT city_code, weather_date, day_weather_code, COUNT(1) AS cnt
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY city_code, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT city_code, weather_date, night_weather_code, COUNT(1) AS cnt
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY city_code, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT city_code, weather_date, day_weather_code
        FROM (
            SELECT
                city_code,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY city_code, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT city_code, weather_date, night_weather_code
        FROM (
            SELECT
                city_code,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY city_code, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            city_code,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_city_feat
        WHERE city_code IS NOT NULL AND city_code <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY city_code, weather_date
    )
    SELECT
        t.city_code,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.city_code = d.city_code AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.city_code = n.city_code AND t.weather_date = n.weather_date
),
weather_prov_mode AS (
    -- prov_code 兜底：把天气表的 areacode 归一到省码（前2位 + '0000'）
    WITH weather_prov_feat AS (
        SELECT
            CONCAT(SUBSTR(areacode, 1, 2), '0000') AS prov_code,
            weather_date,
            day_weather_code,
            day_air_temperature,
            night_weather_code,
            night_air_temperature
        FROM weather_feat
        WHERE areacode RLIKE '^[0-9]{6}$'
    ),
    day_weather_cnt AS (
        SELECT prov_code, weather_date, day_weather_code, COUNT(1) AS cnt
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND day_weather_code IS NOT NULL AND day_weather_code <> ''
        GROUP BY prov_code, weather_date, day_weather_code
    ),
    night_weather_cnt AS (
        SELECT prov_code, weather_date, night_weather_code, COUNT(1) AS cnt
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND night_weather_code IS NOT NULL AND night_weather_code <> ''
        GROUP BY prov_code, weather_date, night_weather_code
    ),
    day_weather_pick AS (
        SELECT prov_code, weather_date, day_weather_code
        FROM (
            SELECT
                prov_code,
                weather_date,
                day_weather_code,
                ROW_NUMBER() OVER (PARTITION BY prov_code, weather_date ORDER BY cnt DESC, day_weather_code DESC) AS rn
            FROM day_weather_cnt
        ) t
        WHERE rn = 1
    ),
    night_weather_pick AS (
        SELECT prov_code, weather_date, night_weather_code
        FROM (
            SELECT
                prov_code,
                weather_date,
                night_weather_code,
                ROW_NUMBER() OVER (PARTITION BY prov_code, weather_date ORDER BY cnt DESC, night_weather_code DESC) AS rn
            FROM night_weather_cnt
        ) t
        WHERE rn = 1
    ),
    temp_avg AS (
        SELECT
            prov_code,
            weather_date,
            CAST(ROUND(AVG(CAST(day_air_temperature AS DOUBLE)), 0) AS STRING) AS day_air_temperature,
            CAST(ROUND(AVG(CAST(night_air_temperature AS DOUBLE)), 0) AS STRING) AS night_air_temperature
        FROM weather_prov_feat
        WHERE prov_code IS NOT NULL AND prov_code <> ''
          AND day_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
          AND night_air_temperature RLIKE '^-?[0-9]+(\\.[0-9]+)?$'
        GROUP BY prov_code, weather_date
    )
    SELECT
        t.prov_code,
        t.weather_date,
        d.day_weather_code,
        t.day_air_temperature,
        n.night_weather_code,
        t.night_air_temperature
    FROM temp_avg t
    LEFT JOIN day_weather_pick d
        ON t.prov_code = d.prov_code AND t.weather_date = d.weather_date
    LEFT JOIN night_weather_pick n
        ON t.prov_code = n.prov_code AND t.weather_date = n.weather_date
),
joined AS (
    SELECT
        h.store_code,
        h.store_name,
        h.biz_date,
        h.biz_hour,
        h.biz_hour_seq,
        h.order_ds,
        COALESCE(hf.day_of_week, mc.week_day, DAYOFWEEK(TO_DATE(h.biz_date, 'yyyymmdd'))) AS day_of_week,
        NVL(hf.is_solar_term, 0) AS is_solar_term,
        NVL(hf.is_working_day, 0) AS is_working_day,
        NVL(hf.holiday_type, 0) AS holiday_type,
        NVL(hf.other_holiday_type, 0) AS other_holiday_type,
        NVL(hf.is_holiday, 0) AS is_holiday,
        NVL(hf.is_weekend, 0) AS is_weekend,
        NVL(hf.is_makeup_workday, 0) AS is_makeup_workday,
        NVL(hf.days_to_holiday, 0) AS days_to_holiday,
        NVL(hf.days_after_holiday, 0) AS days_after_holiday,
        NVL(hf.is_holiday_lead_1, 0) AS is_holiday_lead_1,
        NVL(hf.is_holiday_lead_3, 0) AS is_holiday_lead_3,
        NVL(hf.is_holiday_lead_7, 0) AS is_holiday_lead_7,
        NVL(hf.is_holiday_lag_1, 0) AS is_holiday_lag_1,
        NVL(hf.is_holiday_lag_3, 0) AS is_holiday_lag_3,
        NVL(hf.is_holiday_lag_7, 0) AS is_holiday_lag_7,
        hf.holiday_span_day_idx,
        hf.holiday_span_days,
        mc.date_attribute,
        mc.festival_holiday,
        NVL(mc.festival_holiday_num, 0) AS festival_holiday_num,
        NVL(mc.rest_day_status, 0) AS rest_day_status,
        NVL(mc.sales_blacklist, 0) AS sales_blacklist,
        COALESCE(w.areacode, vs.city_code, vs.prov_code) AS areacode,
        COALESCE(w.day_weather_code, wa.day_weather_code, wc.day_weather_code, wp.day_weather_code) AS day_weather_code,
        COALESCE(w.day_air_temperature, wa.day_air_temperature, wc.day_air_temperature, wp.day_air_temperature) AS day_air_temperature,
        COALESCE(w.night_weather_code, wa.night_weather_code, wc.night_weather_code, wp.night_weather_code) AS night_weather_code,
        COALESCE(w.night_air_temperature, wa.night_air_temperature, wc.night_air_temperature, wp.night_air_temperature) AS night_air_temperature,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN COALESCE(w.day_weather_code, wa.day_weather_code, wc.day_weather_code, wp.day_weather_code)
            ELSE COALESCE(w.night_weather_code, wa.night_weather_code, wc.night_weather_code, wp.night_weather_code)
        END AS weather_code,
        CASE
            WHEN h.biz_hour >= 8 AND h.biz_hour < 18 THEN COALESCE(w.day_air_temperature, wa.day_air_temperature, wc.day_air_temperature, wp.day_air_temperature)
            ELSE COALESCE(w.night_air_temperature, wa.night_air_temperature, wc.night_air_temperature, wp.night_air_temperature)
        END AS air_temperature
    FROM hour_spine h
    LEFT JOIN valid_store vs
        ON h.store_code = vs.store_code
    LEFT JOIN holiday_feat hf
        ON h.biz_date = hf.date_key
    LEFT JOIN marketing_calendar mc
        ON h.biz_date = mc.use_date
    LEFT JOIN weather_feat w
        ON h.store_code = w.store_code
       AND h.order_ds = w.weather_date
    LEFT JOIN weather_area_mode wa
        ON wa.areacode = w.areacode
       AND wa.weather_date = h.order_ds
    LEFT JOIN weather_city_mode wc
        ON wc.city_code = vs.city_code
       AND wc.weather_date = h.order_ds
    LEFT JOIN weather_prov_mode wp
        ON wp.prov_code = vs.prov_code
       AND wp.weather_date = h.order_ds
)
SELECT
    store_code,
    store_name,
    biz_date,
    biz_hour,
    biz_hour_seq,
    order_ds,
    day_of_week,
    is_solar_term,
    is_working_day,
    holiday_type,
    other_holiday_type,
    is_holiday,
    is_weekend,
    is_makeup_workday,
    days_to_holiday,
    days_after_holiday,
    is_holiday_lead_1,
    is_holiday_lead_3,
    is_holiday_lead_7,
    is_holiday_lag_1,
    is_holiday_lag_3,
    is_holiday_lag_7,
    holiday_span_day_idx,
    holiday_span_days,
    date_attribute,
    festival_holiday,
    festival_holiday_num,
    rest_day_status,
    sales_blacklist,
    areacode,
    weather_code,
    air_temperature,
    day_weather_code,
    day_air_temperature,
    night_weather_code,
    night_air_temperature,
    SIN(2 * PI() * biz_hour_seq / 24.0) AS hour_sin,
    COS(2 * PI() * biz_hour_seq / 24.0) AS hour_cos,
    IF(biz_hour BETWEEN 11 AND 13, 1, 0) AS is_lunch_peak,
    IF(biz_hour BETWEEN 17 AND 20, 1, 0) AS is_dinner_peak,
    IF(biz_hour < 8, 1, 0) AS is_after_midnight,
    GETDATE() AS etl_time
FROM joined
;

-- =============================================================================
-- 验证 SQL（手工执行）
-- =============================================================================
-- -- 1) 每店每天应固定 24 行
SELECT store_code, biz_date, COUNT(1) AS hour_row_cnt
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
WHERE ds = '${bizdate}'
GROUP BY store_code, biz_date
HAVING COUNT(1) <> 24
LIMIT 20;
--
-- -- 2) 日历/高低峰是否挂上
-- SELECT
--     biz_date,
--     MAX(date_attribute) AS date_attribute,
--     MAX(is_holiday) AS is_holiday,
--     MAX(festival_holiday) AS festival_holiday
-- FROM argo_2.dwd_dish_seq2seq_hour_covariate_di
-- WHERE ds = '${bizdate}'
-- GROUP BY biz_date;
--
-- -- 3) 天气按小时切换是否正确
-- SELECT biz_hour, weather_code, air_temperature, day_weather_code, night_weather_code
-- FROM argo_2.dwd_dish_seq2seq_hour_covariate_di
-- WHERE ds = '${bizdate}'
--   AND store_code = '100644'
-- ORDER BY biz_hour;




SELECT *
FROM argo_2_dev.dwd_dish_seq2seq_hour_covariate_di
WHERE ds = '20260611';
