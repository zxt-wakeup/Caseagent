--odps sql
--********************************************************************--
--功能说明：
-- 活动套餐预测模型特征测试表
-- 1. 在原特征基础上新增 is_available_today
-- 2. 只生成 门店-套餐-日期 粒度特征
-- 3. 去掉 dish_code / dish_unicode / dish_name / real_qty 菜品明细字段
-- 4. 不修改正式表，仅写入 alg_prd_dev 测试表
--********************************************************************--

set odps.sql.type.system.odps2 = true;

---
-- 1. 创建套餐级特征测试表
---

DROP TABLE IF EXISTS alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test;

CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test (
    store_code STRING,
    store_name STRING,
    package_dish_code STRING,
    package_dish_name STRING,
    area_city_id STRING,
    pro_id STRING,
    combo_for_psnnum STRING,
    ds STRING,
    day_of_week STRING,

    sold_start_time DATETIME,
    sold_ent_time DATETIME,
    use_start_date DATETIME,
    use_end_date DATETIME,

    coupon_cnt BIGINT,
    ch_offline INT,
    ch_unlimited INT,
    ch_live INT,
    ch_live_card INT,
    date_type_fixed INT,
    date_type_range INT,
    time_limited INT,
    time_all_day INT,

    avail_mon INT,
    avail_tue INT,
    avail_wed INT,
    avail_thu INT,
    avail_fri INT,
    avail_sat INT,
    avail_sun INT,

    restrict_weekday_cnt DOUBLE,
    restrict_date_cnt DOUBLE,
    has_holiday_rule INT,
    has_date_rule INT,
    has_time_period_rule INT,

    is_sale INT,
    is_available_today INT,

    day_weather_code STRING,
    day_air_temperature STRING,
    night_weather_code STRING,
    night_air_temperature STRING,

    num_residence STRING,
    num_school INT,
    num_shopping INT,
    num_catering INT,
    num_sights INT,

    pos_cnt BIGINT,
    avg_temp DOUBLE,
    diurnal_temp_diff DOUBLE,
    is_bad_weather INT,

    is_marketing INT,

    is_solar_term INT,
    is_working_day INT,
    holiday_type INT,
    other_holiday_type INT,
    is_holiday INT,
    is_weekend INT,
    is_makeup_workday INT,
    days_to_holiday INT,
    days_after_holiday INT,
    is_holiday_lead_1 INT,
    is_holiday_lead_3 INT,
    is_holiday_lead_7 INT,
    is_holiday_lag_1 INT,
    is_holiday_lag_3 INT,
    is_holiday_lag_7 INT,
    holiday_span_day_idx INT,
    holiday_span_days BIGINT
)
PARTITIONED BY (dayss STRING)
STORED AS ALIORC
TBLPROPERTIES ('comment'='活动套餐预测模型套餐级特征测试表，新增is_available_today，去掉dish_unicode菜品明细字段');

---
-- 2. 写入套餐级特征测试表
---

INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test PARTITION(dayss='${bizdate}')

WITH store_map AS
(
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

coupon_level_base AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.dish_code AS package_dish_code,
        st.ds,

        IF(st.sold_start_time < st.use_start_date, st.sold_start_time, st.use_start_date) AS sold_start_time,
        IF(st.sold_ent_time > st.use_end_date, st.sold_ent_time, st.use_end_date) AS sold_ent_time,

        st.use_start_date,
        st.use_end_date,
        st.show_channel,
        st.use_date_type,
        st.use_time_type,
        st.days_of_week,
        st.holidays,
        st.date_list AS raw_date_list,
        st.time_period,

        weekday(
            cast(
                concat(
                    substr(cast(st.ds AS string), 1, 4),
                    '-',
                    substr(cast(st.ds AS string), 5, 2),
                    '-',
                    substr(cast(st.ds AS string), 7, 2),
                    ' 00:00:00'
                ) AS datetime
            )
        ) + 1 AS ds_day_of_week,

        concat(
            substr(cast(st.ds AS string), 1, 4),
            '-',
            substr(cast(st.ds AS string), 5, 2),
            '-',
            substr(cast(st.ds AS string), 7, 2)
        ) AS ds_date_str

    FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${month_2}
      AND st.ds <= ${bizdate}
      AND st.template_type = '兑换券'
      AND st.dish_code IS NOT NULL
),

coupon_level_date AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        sold_start_time,
        sold_ent_time,
        use_start_date,
        use_end_date,
        show_channel,
        use_date_type,
        use_time_type,
        days_of_week,
        holidays,
        time_period,
        ds_day_of_week,
        ds_date_str,

        -- 将 holidays 对应节日日期拼接到 date_list 后面
        -- 当前已知 holidays 主要为：劳动、清明、\N
        CASE
            WHEN holidays IS NULL OR trim(holidays) = '' OR holidays = '\\N' THEN raw_date_list
            ELSE concat(
                CASE
                    WHEN raw_date_list IS NULL OR trim(raw_date_list) = '' OR raw_date_list = '\\N' THEN ''
                    ELSE raw_date_list
                END,

                CASE
                    WHEN instr(holidays, '清明') > 0
                     AND (raw_date_list IS NULL OR trim(raw_date_list) = '' OR raw_date_list = '\\N')
                    THEN '"2026-04-04","2026-04-05","2026-04-06"'
                    WHEN instr(holidays, '清明') > 0
                    THEN ',"2026-04-04","2026-04-05","2026-04-06"'
                    ELSE ''
                END,

                CASE
                    WHEN instr(holidays, '劳动') > 0
                     AND (
                            raw_date_list IS NULL
                            OR trim(raw_date_list) = ''
                            OR raw_date_list = '\\N'
                         )
                     AND instr(holidays, '清明') = 0
                    THEN '"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"'
                    WHEN instr(holidays, '劳动') > 0
                    THEN ',"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"'
                    ELSE ''
                END
            )
        END AS date_list

    FROM coupon_level_base
),

coupon_level AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        sold_start_time,
        sold_ent_time,
        use_start_date,
        use_end_date,
        show_channel,
        use_date_type,
        use_time_type,
        days_of_week,
        holidays,
        date_list,
        time_period,

        -- 明细券级：当前 ds 当天是否可用
        -- 1. 在有效时间范围内
        -- 2. 不在 days_of_week 禁用周几中
        -- 3. 不在 date_list 禁用日期中
        -- date_list 已额外拼接 holidays 对应的节日日期
        CASE
            WHEN
                (
                    sold_start_time IS NULL
                    OR ds >= replace(substr(cast(sold_start_time AS string), 1, 10), '-', '')
                )
                AND (
                    sold_ent_time IS NULL
                    OR ds <= replace(substr(cast(sold_ent_time AS string), 1, 10), '-', '')
                )
                AND (
                    days_of_week IS NULL
                    OR trim(days_of_week) = ''
                    OR days_of_week = '\\N'
                    OR instr(
                        concat(',', days_of_week, ','),
                        concat(',', cast(ds_day_of_week AS string), ',')
                    ) = 0
                )
                AND (
                    date_list IS NULL
                    OR trim(date_list) = ''
                    OR date_list = '\\N'
                    OR instr(
                        date_list,
                        concat('"', ds_date_str, '"')
                    ) = 0
                )
            THEN 1
            ELSE 0
        END AS coupon_available_flag

    FROM coupon_level_date
),

coupon_feature AS (
    SELECT
        store_code,
        package_dish_code,
        ds,

        min(sold_start_time) AS sold_start_time,
        max(sold_ent_time) AS sold_ent_time,
        min(use_start_date) AS use_start_date,
        max(use_end_date) AS use_end_date,

        count(*) AS coupon_cnt,

        max(case when show_channel = '线下活动' then 1 else 0 end) AS ch_offline,
        max(case when show_channel = '不限制' then 1 else 0 end) AS ch_unlimited,
        max(case when show_channel = '仅直播间展示' then 1 else 0 end) AS ch_live,
        max(case when show_channel = '直播间+获客卡' then 1 else 0 end) AS ch_live_card,

        max(case when use_date_type = '指定日期' then 1 else 0 end) AS date_type_fixed,
        max(case when use_date_type = '指定天数' then 1 else 0 end) AS date_type_range,

        max(case when use_time_type = '仅限定时间可用' then 1 else 0 end) AS time_limited,
        max(case when use_time_type = '全天可用' then 1 else 0 end) AS time_all_day,

        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '1') then 1 else 0 end) AS avail_mon,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '2') then 1 else 0 end) AS avail_tue,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '3') then 1 else 0 end) AS avail_wed,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '4') then 1 else 0 end) AS avail_thu,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '5') then 1 else 0 end) AS avail_fri,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '6') then 1 else 0 end) AS avail_sat,
        max(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' or not array_contains(split(days_of_week, ','), '7') then 1 else 0 end) AS avail_sun,

        avg(case when days_of_week is null or trim(days_of_week) = '' or days_of_week = '\\N' then 0 else size(split(days_of_week, ',')) end) AS restrict_weekday_cnt,
        avg(case when date_list is null or trim(date_list) = '' or date_list = '\\N' then 0 else size(split(date_list, ',')) end) AS restrict_date_cnt,

        max(case when holidays is not null and trim(holidays) <> '' and holidays <> '\\N' then 1 else 0 end) AS has_holiday_rule,
        max(case when date_list is not null and trim(date_list) <> '' and date_list <> '\\N' then 1 else 0 end) AS has_date_rule,
        max(case when time_period is not null and trim(time_period) <> '' and time_period <> '\\N' then 1 else 0 end) AS has_time_period_rule,

        -- 同一店+套餐+日期，只要任意一张券可用，则当天可用
        max(coupon_available_flag) AS is_available_today

    FROM coupon_level
    GROUP BY
        store_code,
        package_dish_code,
        ds
),

a_base AS (
    -- 原表是套餐-菜品明细粒度
    -- 这里聚合到 门店-套餐-日期 粒度
    -- 去掉 dish_code / dish_unicode / dish_name / real_qty
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        max(st.store_name) AS store_name,
        st.package_dish_code,
        max(st.package_dish_name) AS package_dish_name,
        max(st.area_city_id) AS area_city_id,
        max(st.pro_id) AS pro_id,
        max(st.combo_for_psnnum) AS combo_for_psnnum,
        st.ds,
        cast(max(st.day_of_week) AS string) AS day_of_week
    FROM alg_prd.dwd_pg_regularly_task_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${month_2}
      AND st.ds <= ${bizdate}
      AND st.store_code IS NOT NULL
      AND st.package_dish_code IS NOT NULL
      AND st.ds IS NOT NULL
    GROUP BY
        COALESCE(sm.store_new_code, st.store_code),
        st.package_dish_code,
        st.ds
),

is_mark AS (
    SELECT
        package_dish_code,
        if(is_marketing = '是', 1, 0) AS is_marketing
    FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
    WHERE ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
),

holiday_imformation AS (
    SELECT
        date_key AS ds,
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
        holiday_span_days
    FROM alg_prd.dim_date_holiday_feat
),

weather AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.ds,
        case
            when st.day_weather = '雾' then '18'
            when st.day_weather = '大雨' then '09'
            when st.day_weather = '中雨' then '08'
            when st.day_weather = '大暴雨' then '11'
            when st.day_weather = '阵雨' then '03'
            when st.day_weather = '多云' then '01'
            when st.day_weather = '晴' then '00'
            when st.day_weather = '小雨' then '07'
            when st.day_weather = '阴' then '02'
            when st.day_weather = '暴雨' then '10'
            when st.day_weather = '雷阵雨' then '04'
            else st.day_weather_code
        end AS day_weather_code,
        st.day_air_temperature,
        case
            when st.night_weather = '雾' then '18'
            when st.night_weather = '大雨' then '09'
            when st.night_weather = '中雨' then '08'
            when st.night_weather = '大暴雨' then '11'
            when st.night_weather = '阵雨' then '03'
            when st.night_weather = '多云' then '01'
            when st.night_weather = '晴' then '00'
            when st.night_weather = '小雨' then '07'
            when st.night_weather = '阴' then '02'
            when st.night_weather = '暴雨' then '10'
            when st.night_weather = '雷阵雨' then '04'
            else st.night_weather_code
        end AS night_weather_code,
        st.night_air_temperature
    FROM alg_prd.ods_future_weather_week_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${month_2}
      AND st.ds <= ${bizdate}
),

poi AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        nvl(st.num_residence, 0) AS num_residence,
        if(nvl(st.num_school, 0) >= 1, 1, 0) AS num_school,
        if(nvl(st.num_shopping, 0) >= 1, 1, 0) AS num_shopping,
        case
            when nvl(st.num_catering, 0) > 0  and nvl(st.num_catering, 0) <= 5  then 1
            when nvl(st.num_catering, 0) > 5  and nvl(st.num_catering, 0) <= 10 then 2
            when nvl(st.num_catering, 0) > 10 and nvl(st.num_catering, 0) <= 15 then 3
            when nvl(st.num_catering, 0) > 15 and nvl(st.num_catering, 0) <= 20 then 4
            when nvl(st.num_catering, 0) > 20 and nvl(st.num_catering, 0) <= 25 then 5
            when nvl(st.num_catering, 0) > 25 and nvl(st.num_catering, 0) <= 30 then 6
            when nvl(st.num_catering, 0) > 30 and nvl(st.num_catering, 0) <= 35 then 7
            when nvl(st.num_catering, 0) > 35 and nvl(st.num_catering, 0) <= 40 then 8
            when nvl(st.num_catering, 0) > 40 and nvl(st.num_catering, 0) <= 45 then 9
            when nvl(st.num_catering, 0) > 45 then 0
            else 0
        end AS num_catering,
        case
            when nvl(st.num_sights, 0) = 0 then 0
            when nvl(st.num_sights, 0) = 1 then 1
            when nvl(st.num_sights, 0) = 2 then 2
            when nvl(st.num_sights, 0) = 3 then 3
            when nvl(st.num_sights, 0) = 4 then 4
            when nvl(st.num_sights, 0) >= 5 then 5
            else 0
        end AS num_sights
    FROM alg_prd.ods_store_poi_features_df st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds = '20240710'
),

sale_cnt AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.dish_code AS package_dish_code,
        st.ds,
        count(distinct st.pos_id) AS pos_cnt
    FROM edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${month_2}
      AND st.ds <= ${bizdate}
      AND st.dish_type = '4'
      AND st.pos_id IN (
            SELECT pos_id
            FROM edw_prd.dwd_trd_pos_bill_di
            WHERE ds >= ${month_2}
              AND ds <= ${bizdate}
              AND pay_status = '2'
        )
    GROUP BY
        COALESCE(sm.store_new_code, st.store_code),
        st.dish_code,
        st.ds
)

SELECT
    COALESCE(a.store_code, c.store_code) AS store_code,
    a.store_name,
    COALESCE(a.package_dish_code, c.package_dish_code) AS package_dish_code,
    a.package_dish_name,
    a.area_city_id,
    a.pro_id,
    a.combo_for_psnnum,
    COALESCE(a.ds, c.ds) AS ds,
    COALESCE(
        a.day_of_week,
        cast(
            weekday(
                cast(
                    concat(
                        substr(cast(c.ds AS string), 1, 4),
                        '-',
                        substr(cast(c.ds AS string), 5, 2),
                        '-',
                        substr(cast(c.ds AS string), 7, 2),
                        ' 00:00:00'
                    ) AS datetime
                )
            ) + 1 AS string
        )
    ) AS day_of_week,

    c.sold_start_time,
    c.sold_ent_time,
    c.use_start_date,
    c.use_end_date,

    c.coupon_cnt,
    c.ch_offline,
    c.ch_unlimited,
    c.ch_live,
    c.ch_live_card,
    c.date_type_fixed,
    c.date_type_range,
    c.time_limited,
    c.time_all_day,

    c.avail_mon,
    c.avail_tue,
    c.avail_wed,
    c.avail_thu,
    c.avail_fri,
    c.avail_sat,
    c.avail_sun,

    c.restrict_weekday_cnt,
    c.restrict_date_cnt,
    c.has_holiday_rule,
    c.has_date_rule,
    c.has_time_period_rule,

    case
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '1' and c.avail_mon = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '2' and c.avail_tue = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '3' and c.avail_wed = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '4' and c.avail_thu = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '5' and c.avail_fri = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '6' and c.avail_sat = 0 then 0
        when COALESCE(a.day_of_week, cast(weekday(cast(concat(substr(cast(c.ds AS string), 1, 4), '-', substr(cast(c.ds AS string), 5, 2), '-', substr(cast(c.ds AS string), 7, 2), ' 00:00:00') AS datetime)) + 1 AS string)) = '7' and c.avail_sun = 0 then 0
        else 1
    end AS is_sale,

    c.is_available_today,

    w.day_weather_code,
    w.day_air_temperature,
    w.night_weather_code,
    w.night_air_temperature,

    p.num_residence,
    p.num_school,
    p.num_shopping,
    p.num_catering,
    p.num_sights,

    nvl(s.pos_cnt, 0) AS pos_cnt,

    cast((nvl(w.day_air_temperature, 0) + nvl(w.night_air_temperature, 0)) / 2.0 AS double) AS avg_temp,
    cast(nvl(w.day_air_temperature, 0) - nvl(w.night_air_temperature, 0) AS double) AS diurnal_temp_diff,

    case
        when w.day_weather_code in ('07', '08', '09', '10', '11', '04') then 1
        else 0
    end AS is_bad_weather,

    nvl(m.is_marketing, 0) AS is_marketing,

    h.is_solar_term,
    h.is_working_day,
    h.holiday_type,
    h.other_holiday_type,
    h.is_holiday,
    h.is_weekend,
    h.is_makeup_workday,
    h.days_to_holiday,
    h.days_after_holiday,
    h.is_holiday_lead_1,
    h.is_holiday_lead_3,
    h.is_holiday_lead_7,
    h.is_holiday_lag_1,
    h.is_holiday_lag_3,
    h.is_holiday_lag_7,
    h.holiday_span_day_idx,
    h.holiday_span_days

FROM coupon_feature c
LEFT JOIN a_base a
    ON a.store_code = c.store_code
   AND a.package_dish_code = c.package_dish_code
   AND a.ds = c.ds
LEFT JOIN weather w
    ON c.store_code = w.store_code
   AND c.ds = w.ds
LEFT JOIN poi p
    ON c.store_code = p.store_code
LEFT JOIN sale_cnt s
    ON c.store_code = s.store_code
   AND c.package_dish_code = s.package_dish_code
   AND c.ds = s.ds
LEFT JOIN is_mark m
    ON c.package_dish_code = m.package_dish_code
LEFT JOIN holiday_imformation h
    ON c.ds = h.ds
WHERE c.store_code IS NOT NULL
  AND c.package_dish_code IS NOT NULL
  AND c.ds IS NOT NULL
  AND c.store_code <> '\\N'
  AND c.package_dish_code <> '\\N'
  AND c.ds <> '\\N'
;

---
SELECT
  min(ds)
 FROM alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test
 WHERE dayss = '20260512';