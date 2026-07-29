
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_package_feature_df(
--  store_code STRING,
--          store_name STRING,
--          package_dish_code STRING,
--          package_dish_name STRING,
--          area_city_id STRING,
--          pro_id STRING,
--          combo_for_psnnum STRING,
--          ds STRING,
--          day_of_week INT,
--          sold_start_time DATETIME,
--          sold_ent_time DATETIME,
--          use_start_date DATETIME,
--          use_end_date DATETIME,
--          coupon_cnt BIGINT,
--          ch_offline INT,
--          ch_unlimited INT,
--          ch_live INT,
--          ch_live_card INT,
--          date_type_fixed INT,
--          date_type_range INT,
--          time_limited INT,
--          time_all_day INT,
--          avail_mon INT,
--          avail_tue INT,
--          avail_wed INT,
--          avail_thu INT,
--          avail_fri INT,
--          avail_sat INT,
--          avail_sun INT,
--          restrict_weekday_cnt DOUBLE,
--          restrict_date_cnt DOUBLE,
--          has_holiday_rule INT,
--          has_date_rule INT,
--          has_time_period_rule INT,
--          is_available_today INT,
--          available_days BIGINT,
--          no_available_days BIGINT,
--          available_days_rate DOUBLE,
--          sold_start_day STRING,
--          use_start_day STRING,
--          is_breakfast INT,
--          is_lunch INT,
--          is_night INT,
--          day_weather_code STRING,
--          day_air_temperature STRING,
--          night_weather_code STRING,
--          night_air_temperature STRING,
--          num_residence STRING,
--          num_school INT,
--          num_shopping INT,
--          num_catering INT,
--          num_sights INT,
--          pos_cnt BIGINT,
--          avg_temp DOUBLE,
--          diurnal_temp_diff DOUBLE,
--          is_bad_weather INT,
--          is_marketing INT,
--          is_solar_term INT,
--          is_working_day INT,
--          holiday_type INT,
--          other_holiday_type INT,
--          is_holiday INT,
--          is_weekend INT,
--          is_makeup_workday INT,
--          days_to_holiday INT,
--          days_after_holiday INT,
--          is_holiday_lead_1 INT,
--          is_holiday_lead_3 INT,
--          is_holiday_lead_7 INT,
--          is_holiday_lag_1 INT,
--          is_holiday_lag_3 INT,
--          is_holiday_lag_7 INT,
--          holiday_span_day_idx INT,
--          holiday_span_days BIGINT,
--          table_qty BIGINT,
--          date_attribute INT,
--          rest_day_status INT,
--          baseline_for STRING,
--          coupon_template_cnt BIGINT,
--          purchase_today BIGINT,
--          verify_today BIGINT,
--          purchase_today_verified BIGINT,
--          purchase_yesterday BIGINT,
--          verify_yesterday BIGINT,
--          purchase_yesterday_verified BIGINT,
--          purchase_2d_ago BIGINT,
--          verify_2d_ago BIGINT,
--          purchase_2d_ago_verified BIGINT,
--          purchase_3d BIGINT,
--          verify_3d BIGINT,
--          purchase_3d_verified BIGINT,
--          total_verify BIGINT,
--          total_unverify BIGINT,
--          total_purchase BIGINT,
--          dish_verify_rate DOUBLE,
--          today_verify_purchase_ratio DOUBLE,
--          yesterday_verify_purchase_ratio DOUBLE,
--          verify_purchase_ratio_2d_ago DOUBLE,
--          verify_purchase_ratio_3d DOUBLE,
--          purchase_today_final_verify_rate DOUBLE,
--          purchase_yesterday_final_verify_rate DOUBLE,
--          purchase_2d_ago_final_verify_rate DOUBLE,
--          purchase_3d_final_verify_rate DOUBLE,
--          max_coupon_verify_rate DOUBLE,
--          min_coupon_verify_rate DOUBLE,
--          avg_coupon_verify_rate DOUBLE,
--          purchase_today_share DOUBLE,
--          verify_today_share DOUBLE,
--          purchase_yesterday_share DOUBLE,
--          verify_yesterday_share DOUBLE,
--          purchase_2d_ago_share DOUBLE,
--          verify_2d_ago_share DOUBLE,
--          purchase_3d_share DOUBLE,
--          verify_3d_share DOUBLE,
--          total_purchase_share DOUBLE,
--          total_verify_share DOUBLE,
--          purchase_today_yesterday_diff BIGINT,
--          verify_today_yesterday_diff BIGINT,
--          purchase_today_yesterday_growth DOUBLE,
--          verify_today_yesterday_growth DOUBLE,
--          purchase_yesterday_2d_growth DOUBLE,
--          verify_yesterday_2d_growth DOUBLE
-- )
-- PARTITIONED BY (yesterday STRING)
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='套餐预测特征');

---
select replace(DATE_ADD(TO_DATE(CAST('20260501' AS STRING),'yyyyMMdd'),1),'-','');
-- INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test PARTITION (dayss = '${bizdate}')
CREATE table uat.dwd_forecast_dish_package_feature_0608a LIFECYCLE 30 as
WITH store_map AS 
(
    SELECT  store_old_code
            ,store_old_name
            ,store_new_code
            ,store_new_name
    FROM    udi.manual_feishu_jm_store_mapping
)
,date_spine AS 
(
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),1),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),2),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),3),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),4),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),5),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),6),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),7),'-','') AS ds
    UNION ALL
    SELECT REPLACE(DATE_ADD(TO_DATE(CAST(${bizdate} AS STRING),'yyyyMMdd'),8),'-','') AS ds
)
,coupon_latest AS 
(
    SELECT  poi_id
            ,product_id
            ,product_name
            ,store_code
            ,store_name
            ,item_code
            ,item_name
            ,out_id
            ,sold_start_time
            ,sold_ent_time
            ,use_start_date
            ,use_end_date
            ,update_time
            ,create_time
            ,origin_amount
            ,actual_amount
            ,show_channel
            ,use_date_type
            ,day_duration
            ,can_no_use_date
            ,enable
            ,days_of_week
            ,holidays
            ,date_list
            ,holiday_dates
            ,use_time_type
            ,status
            ,time_period
            ,template_type
            ,dish_code
            ,dish_unicode
            ,dish_show_name
            , 1 as tag
    FROM    alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    WHERE   ds = ${bizdate}
    AND     template_type = '兑换券'
    AND     dish_code IS NOT NULL
)
,coupon_future AS 
(
    SELECT  f.*
            ,d.ds
    FROM    coupon_latest f
    JOIN    (select ds,1 as tag from date_spine) d
    ON      f.tag = d.tag
)
,coupon_level_base AS 
(
    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,st.dish_code AS package_dish_code
            ,st.ds
            ,sold_start_time  --券的售卖开始时间
            ,sold_ent_time   -- 券的售卖结束时间
            ,st.use_start_date
            ,st.use_end_date
            ,st.show_channel
            ,st.use_date_type
            ,st.use_time_type
            ,st.days_of_week
            ,st.holidays
            ,st.date_list AS raw_date_list
            ,st.time_period
            ,WEEKDAY(
                    CAST(CONCAT(SUBSTR(CAST(st.ds AS STRING),1,4),'-',SUBSTR(CAST(st.ds AS STRING),5,2),'-',SUBSTR(CAST(st.ds AS STRING),7,2),' 00:00:00') AS DATETIME)
            ) + 1 AS ds_day_of_week
            ,CONCAT(SUBSTR(CAST(st.ds AS STRING),1,4),'-',SUBSTR(CAST(st.ds AS STRING),5,2),'-',SUBSTR(CAST(st.ds AS STRING),7,2)) AS ds_date_str
    FROM    alg_prd.ads_mbr_marketing_dy_product_info_alg_df st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds >= ${month_2}
    AND     st.ds <= ${bizdate}
    AND     st.template_type = '兑换券'
    AND     st.dish_code IS NOT NULL

    UNION ALL

    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,st.dish_code AS package_dish_code
            ,st.ds
            ,sold_start_time
            ,sold_ent_time
            ,st.use_start_date
            ,st.use_end_date
            ,st.show_channel
            ,st.use_date_type
            ,st.use_time_type
            ,st.days_of_week
            ,st.holidays
            ,st.date_list AS raw_date_list
            ,st.time_period
            ,WEEKDAY(
                    CAST(CONCAT(SUBSTR(CAST(st.ds AS STRING),1,4),'-',SUBSTR(CAST(st.ds AS STRING),5,2),'-',SUBSTR(CAST(st.ds AS STRING),7,2),' 00:00:00') AS DATETIME)
            ) + 1 AS ds_day_of_week
            ,CONCAT(SUBSTR(CAST(st.ds AS STRING),1,4),'-',SUBSTR(CAST(st.ds AS STRING),5,2),'-',SUBSTR(CAST(st.ds AS STRING),7,2)) AS ds_date_str
    FROM    coupon_future st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
)
,coupon_level_date AS 
(
    SELECT  store_code
            ,package_dish_code
            ,ds
            ,sold_start_time
            ,sold_ent_time
            ,use_start_date
            ,use_end_date
            ,show_channel
            ,use_date_type
            ,use_time_type
            ,days_of_week
            ,holidays
            ,time_period
            ,ds_day_of_week
            ,ds_date_str -- 将 holidays 对应节日日期拼接到 date_list 后面
            -- 当前已知 holidays 主要为：劳动、清明、\N
            ,CASE   WHEN holidays IS NULL
                        OR TRIM(holidays) = ''
                        OR holidays = '\\N' THEN raw_date_list
                    ELSE CONCAT(
                   CASE    WHEN raw_date_list IS NULL
                               OR TRIM(raw_date_list) = ''
                               OR raw_date_list = '\\N' THEN '' ELSE raw_date_list END
            ,
                   CASE    WHEN INSTR(holidays,'清明') > 0
                               AND (
                                       raw_date_list IS NULL
                                           OR TRIM(raw_date_list) = ''
                                           OR raw_date_list = '\\N'
                           ) THEN '"2026-04-04","2026-04-05","2026-04-06"'
                           WHEN INSTR(holidays,'清明') > 0 THEN ',"2026-04-04","2026-04-05","2026-04-06"'
                           ELSE ''
                   END
            ,
                   CASE    WHEN INSTR(holidays,'劳动') > 0
                               AND (
                                       raw_date_list IS NULL
                                           OR TRIM(raw_date_list) = ''
                                           OR raw_date_list = '\\N'
                           )
                               AND INSTR(holidays,'清明') = 0 THEN '"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"'
                           WHEN INSTR(holidays,'劳动') > 0 THEN ',"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"'
                           ELSE ''
                   END
            )
            END AS date_list
    FROM    coupon_level_base
)
,coupon_level AS 
(
    SELECT  store_code
            ,package_dish_code
            ,ds
            ,sold_start_time
            ,sold_ent_time
            ,use_start_date
            ,TO_DATE(CONCAT(SUBSTR(use_end_date, 1, 10), ' 23:59:59'), 'yyyy-mm-dd hh:mi:ss') as use_end_date
            ,REPLACE(DATE_ADD(sold_start_time,-1),'-','') as sold_start_day
            ,REPLACE(DATE_ADD(use_start_date,-1),'-','') as use_start_day
            ,show_channel
            ,use_date_type
            ,use_time_type
            ,days_of_week
            ,holidays
            ,date_list
            ,time_period -- 明细券级：当前 ds 当天是否可用
            -- 1. 在有效时间范围内
            -- 2. 不在 days_of_week 禁用周几中
            -- 3. 不在 date_list 禁用日期中
            -- date_list 已额外拼接 holidays 对应的节日日期
            ,CASE   WHEN (use_start_date IS NULL
                        OR ds >= REPLACE(SUBSTR(CAST(use_start_date AS STRING),1,10),'-',''))
                        AND (
                                use_end_date IS NULL
                                    OR ds <= REPLACE(SUBSTR(CAST(use_end_date AS STRING),1,10),'-','')
                    )
                        AND (
                                days_of_week IS NULL
                                    OR TRIM(days_of_week) = ''
                                    OR days_of_week = '\\N'
                                    OR INSTR(CONCAT(',',days_of_week,','),CONCAT(',',CAST(ds_day_of_week AS STRING),',')) = 0
                    )
                        AND (
                                date_list IS NULL
                                    OR TRIM(date_list) = ''
                                    OR date_list = '\\N'
                                    OR INSTR(date_list,CONCAT('"',ds_date_str,'"')) = 0
                    ) THEN 1
                    ELSE 0
            END AS coupon_available_flag,
            ds_day_of_week,
            case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '00:00-07:00[^,]*' then 1
        else 0
    end as is_breakfast,

    case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '10:00-14:00[^,]*' then 1
        else 0
    end as is_lunch,

    case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '22:00-00:00[^,]*' then 1
        else 0
    end as is_night
    FROM    coupon_level_date
)
-- SELECT * from coupon_level where coupon_available_flag=0;
,coupon_feature AS 
(
    SELECT  store_code
            ,package_dish_code
            ,ds
            ,MIN(sold_start_time) AS sold_start_time
            ,MAX(sold_ent_time) AS sold_ent_time
            ,MIN(use_start_date) AS use_start_date
            ,MAX(use_end_date) AS use_end_date
            ,min(sold_start_day) as sold_start_day
            ,min(use_start_day) as use_start_day
            ,COUNT(*) AS coupon_cnt
            ,MAX(CASE    WHEN show_channel = '线下活动' THEN 1 ELSE 0 END) AS ch_offline
            ,MAX(CASE    WHEN show_channel = '不限制' THEN 1 ELSE 0 END) AS ch_unlimited
            ,MAX(CASE    WHEN show_channel = '仅直播间展示' THEN 1 ELSE 0 END) AS ch_live
            ,MAX(CASE    WHEN show_channel = '直播间+获客卡' THEN 1 ELSE 0 END) AS ch_live_card
            ,MAX(CASE    WHEN use_date_type = '指定日期' THEN 1 ELSE 0 END) AS date_type_fixed
            ,MAX(CASE    WHEN use_date_type = '指定天数' THEN 1 ELSE 0 END) AS date_type_range
            ,MAX(CASE    WHEN use_time_type = '仅限定时间可用' THEN 1 ELSE 0 END) AS time_limited
            ,MAX(CASE    WHEN use_time_type = '全天可用' THEN 1 ELSE 0 END) AS time_all_day
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'1') THEN 1 ELSE 0 END
            ) AS avail_mon
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'2') THEN 1 ELSE 0 END
            ) AS avail_tue
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'3') THEN 1 ELSE 0 END
            ) AS avail_wed
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'4') THEN 1 ELSE 0 END
            ) AS avail_thu
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'5') THEN 1 ELSE 0 END
            ) AS avail_fri
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'6') THEN 1 ELSE 0 END
            ) AS avail_sat
            ,MAX(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N'
                            OR NOT ARRAY_CONTAINS(SPLIT(days_of_week,','),'7') THEN 1 ELSE 0 END
            ) AS avail_sun
            ,AVG(
                CASE    WHEN days_of_week IS NULL
                            OR TRIM(days_of_week) = ''
                            OR days_of_week = '\\N' THEN 0 ELSE SIZE(SPLIT(days_of_week,',')) END
            ) AS restrict_weekday_cnt
            ,AVG(
                CASE    WHEN date_list IS NULL
                            OR TRIM(date_list) = ''
                            OR date_list = '\\N' THEN 0 ELSE SIZE(SPLIT(date_list,',')) END
            ) AS restrict_date_cnt
            ,MAX(
                CASE    WHEN holidays IS NOT NULL
                            AND TRIM(holidays) <> ''
                            AND holidays <> '\\N' THEN 1 ELSE 0 END
            ) AS has_holiday_rule
            ,MAX(
                CASE    WHEN date_list IS NOT NULL
                            AND TRIM(date_list) <> ''
                            AND date_list <> '\\N' THEN 1 ELSE 0 END
            ) AS has_date_rule
            ,MAX(
                CASE    WHEN time_period IS NOT NULL
                            AND TRIM(time_period) <> ''
                            AND time_period <> '\\N' THEN 1 ELSE 0 END
            ) AS has_time_period_rule -- 同一店+套餐+日期，只要任意一张券可用，则当天可用
            ,MAX(coupon_available_flag) AS is_available_today
            ,sum(coupon_available_flag) as available_days
            ,COUNT(1) - sum(coupon_available_flag) as no_available_days
            ,sum(coupon_available_flag) / count(1) as available_days_rate
            ,max(is_breakfast) as is_breakfast
            ,max(is_lunch) as is_lunch
            ,max(is_night) as is_night
    FROM    coupon_level
    GROUP BY store_code
             ,package_dish_code
             ,ds
)
,a_base_hist AS 
(
    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,MAX(st.store_name) AS store_name
            ,st.package_dish_code
            ,MAX(st.package_dish_name) AS package_dish_name
            ,MAX(st.area_city_id) AS area_city_id
            ,MAX(st.pro_id) AS pro_id
            ,MAX(st.combo_for_psnnum) AS combo_for_psnnum
            ,st.ds
    FROM    alg_prd.dwd_pg_regularly_task_di st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds >= ${month_2}
    AND     st.ds <= ${bizdate}
    AND     st.store_code IS NOT NULL
    AND     st.package_dish_code IS NOT NULL
    AND     st.ds IS NOT NULL
    GROUP BY COALESCE(sm.store_new_code,st.store_code)
             ,st.package_dish_code
             ,st.ds
)
,a_base_latest AS
(
    SELECT  store_code
            ,store_name
            ,package_dish_code
            ,package_dish_name
            ,area_city_id
            ,pro_id
            ,combo_for_psnnum
            ,1 as tag 
    FROM
    a_base_hist where ds=${bizdate}
)
,a_base_future AS
(
    SELECT  l.store_code
            ,l.store_name
            ,l.package_dish_code
            ,l.package_dish_name
            ,l.area_city_id
            ,l.pro_id
            ,l.combo_for_psnnum
            ,d.ds
    FROM    a_base_latest l
    JOIN     (select ds,1 as tag from date_spine) d
    ON      l.tag = d.tag
)
,a_base AS
(
    SELECT * FROM a_base_hist
    UNION ALL
    SELECT * FROM a_base_future
)
,is_mark AS 
(
    SELECT  package_dish_code
            ,IF(is_marketing = '是',1,0) AS is_marketing
    FROM    alg_prd.dwd_forecast_package_marketing_info_hzy_di
    WHERE   ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
)
,holiday_imformation AS 
(
    SELECT  date_key AS ds
            ,is_solar_term
            ,is_working_day
            ,holiday_type
            ,other_holiday_type
            ,is_holiday
            ,is_weekend
            ,is_makeup_workday
            ,days_to_holiday
            ,days_after_holiday
            ,is_holiday_lead_1
            ,is_holiday_lead_3
            ,is_holiday_lead_7
            ,is_holiday_lag_1
            ,is_holiday_lag_3
            ,is_holiday_lag_7
            ,holiday_span_day_idx
            ,holiday_span_days
    FROM    alg_prd.dim_date_holiday_feat
)
,weather AS 
(
    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,st.ds
            ,CASE   WHEN st.day_weather = '雾' THEN '18'
                    WHEN st.day_weather = '大雨' THEN '09'
                    WHEN st.day_weather = '中雨' THEN '08'
                    WHEN st.day_weather = '大暴雨' THEN '11'
                    WHEN st.day_weather = '阵雨' THEN '03'
                    WHEN st.day_weather = '多云' THEN '01'
                    WHEN st.day_weather = '晴' THEN '00'
                    WHEN st.day_weather = '小雨' THEN '07'
                    WHEN st.day_weather = '阴' THEN '02'
                    WHEN st.day_weather = '暴雨' THEN '10'
                    WHEN st.day_weather = '雷阵雨' THEN '04'
                    ELSE st.day_weather_code
            END AS day_weather_code
            ,st.day_air_temperature
            ,CASE   WHEN st.night_weather = '雾' THEN '18'
                    WHEN st.night_weather = '大雨' THEN '09'
                    WHEN st.night_weather = '中雨' THEN '08'
                    WHEN st.night_weather = '大暴雨' THEN '11'
                    WHEN st.night_weather = '阵雨' THEN '03'
                    WHEN st.night_weather = '多云' THEN '01'
                    WHEN st.night_weather = '晴' THEN '00'
                    WHEN st.night_weather = '小雨' THEN '07'
                    WHEN st.night_weather = '阴' THEN '02'
                    WHEN st.night_weather = '暴雨' THEN '10'
                    WHEN st.night_weather = '雷阵雨' THEN '04'
                    ELSE st.night_weather_code
            END AS night_weather_code
            ,st.night_air_temperature
    FROM    alg_prd.ods_future_weather_week_di st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds >= ${month_2}
)
,poi_o AS 
(
    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,NVL(st.num_residence,0) AS num_residence
            ,IF(NVL(st.num_school,0) >= 1,1,0) AS num_school
            ,IF(NVL(st.num_shopping,0) >= 1,1,0) AS num_shopping
            ,CASE   WHEN NVL(st.num_catering,0) > 0 AND NVL(st.num_catering,0) <= 5 THEN 1
                    WHEN NVL(st.num_catering,0) > 5 AND NVL(st.num_catering,0) <= 10 THEN 2
                    WHEN NVL(st.num_catering,0) > 10 AND NVL(st.num_catering,0) <= 15 THEN 3
                    WHEN NVL(st.num_catering,0) > 15 AND NVL(st.num_catering,0) <= 20 THEN 4
                    WHEN NVL(st.num_catering,0) > 20 AND NVL(st.num_catering,0) <= 25 THEN 5
                    WHEN NVL(st.num_catering,0) > 25 AND NVL(st.num_catering,0) <= 30 THEN 6
                    WHEN NVL(st.num_catering,0) > 30 AND NVL(st.num_catering,0) <= 35 THEN 7
                    WHEN NVL(st.num_catering,0) > 35 AND NVL(st.num_catering,0) <= 40 THEN 8
                    WHEN NVL(st.num_catering,0) > 40 AND NVL(st.num_catering,0) <= 45 THEN 9
                    WHEN NVL(st.num_catering,0) > 45 THEN 0
                    ELSE 0
            END AS num_catering
            ,CASE   WHEN NVL(st.num_sights,0) = 0 THEN 0
                    WHEN NVL(st.num_sights,0) = 1 THEN 1
                    WHEN NVL(st.num_sights,0) = 2 THEN 2
                    WHEN NVL(st.num_sights,0) = 3 THEN 3
                    WHEN NVL(st.num_sights,0) = 4 THEN 4
                    WHEN NVL(st.num_sights,0) >= 5 THEN 5
                    ELSE 0
            END AS num_sights
    FROM    alg_prd.ods_store_poi_features_df st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds = '20240710'
),
poi as (
    select store_code,
            max(num_residence) as num_residence,
            max(num_school) as num_school,
            max(num_shopping) as num_shopping,
            max(num_catering) as num_catering,
            max(num_sights) as num_sights
     from poi_o GROUP BY store_code
)
,
 real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds >= ${month_2} and ds<=${bizdate}
    )
,real_data_sum as (
    select store_code,ds,sum(real_qty) as real_table_qty
    from real_data
    group by store_code,ds

    UNION 
    SELECT store_code,
                ds
          ,SUM(forecast_qty) AS real_table_qty  -- 预测值代替
        FROM alg_prd.ads_forecast_table_evaluation_di
        WHERE ds > '${bizdate}' 
          AND model = 'final' 
        GROUP BY store_code,ds
)
-- select ds,COUNT(1) from real_data_sum group by ds;
,
gdf_imf as (
    SELECT
        replace(use_date,'-','') as ds,
        date_attribute,
        rest_day_status
 FROM argo_2.src_ieos_marketing_calendar_df
 WHERE ds = ${bizdate}
)
,sale_cnt AS 
(
    SELECT  COALESCE(sm.store_new_code,st.store_code) AS store_code
            ,st.dish_code AS package_dish_code
            ,st.ds
            ,COUNT(DISTINCT st.pos_id) AS pos_cnt
    FROM    edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds >= ${month_2}
    AND     st.ds <= ${bizdate}
    AND     st.dish_type = '4'
    AND     st.pos_id IN (
                SELECT  pos_id
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= ${month_2}
                AND     ds <= ${bizdate}
                AND     pay_status = '2'
            ) 
    GROUP BY COALESCE(sm.store_new_code,st.store_code)
             ,st.dish_code
             ,st.ds
),
base_line_forecast AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        adb_time,
        forecast_qty AS for3_qty
    FROM alg_prd.dwd_forecast_package_model_new_revise_di
    WHERE ds > '20260301'  and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -2) as string), '-', '')
),
end1 as (
SELECT  
        DISTINCT 
        COALESCE(a.store_code,c.store_code) AS store_code
        ,a.store_name
        ,COALESCE(a.package_dish_code,c.package_dish_code) AS package_dish_code
        ,a.package_dish_name
        ,a.area_city_id
        ,a.pro_id
        ,a.combo_for_psnnum
        ,COALESCE(a.ds,c.ds) AS ds
        ,DAYOFWEEK(TO_DATE(COALESCE(a.ds,c.ds),'YYYYMMDD')) as day_of_week
        ,c.sold_start_time
        ,c.sold_ent_time
        ,c.use_start_date
        ,c.use_end_date
        ,c.coupon_cnt
        ,c.ch_offline
        ,c.ch_unlimited
        ,c.ch_live
        ,c.ch_live_card
        ,c.date_type_fixed
        ,c.date_type_range
        ,c.time_limited
        ,c.time_all_day
        ,c.avail_mon
        ,c.avail_tue
        ,c.avail_wed
        ,c.avail_thu
        ,c.avail_fri
        ,c.avail_sat
        ,c.avail_sun
        ,c.restrict_weekday_cnt
        ,c.restrict_date_cnt
        ,c.has_holiday_rule
        ,c.has_date_rule
        ,c.has_time_period_rule
        ,c.is_available_today
        ,c.available_days
        ,c.no_available_days
        ,c.available_days_rate
        ,c.sold_start_day
        ,c.use_start_day
        ,c.is_breakfast
        ,c.is_lunch
        ,c.is_night
        ,w.day_weather_code
        ,w.day_air_temperature
        ,w.night_weather_code
        ,w.night_air_temperature
        ,p.num_residence
        ,p.num_school
        ,p.num_shopping
        ,p.num_catering
        ,p.num_sights
        ,s.pos_cnt AS pos_cnt
        ,CAST((NVL(w.day_air_temperature,0) + NVL(w.night_air_temperature,0)) / 2.0 AS DOUBLE) AS avg_temp
        ,CAST(NVL(w.day_air_temperature,0) - NVL(w.night_air_temperature,0) AS DOUBLE) AS diurnal_temp_diff
        ,CASE   WHEN w.day_weather_code IN ('07','08','09','10','11','04') THEN 1
                ELSE 0
        END AS is_bad_weather
        ,NVL(m.is_marketing,0) AS is_marketing
        ,h.is_solar_term
        ,h.is_working_day
        ,h.holiday_type
        ,h.other_holiday_type
        ,h.is_holiday
        ,h.is_weekend
        ,h.is_makeup_workday
        ,h.days_to_holiday
        ,h.days_after_holiday
        ,h.is_holiday_lead_1
        ,h.is_holiday_lead_3
        ,h.is_holiday_lead_7
        ,h.is_holiday_lag_1
        ,h.is_holiday_lag_3
        ,h.is_holiday_lag_7
        ,h.holiday_span_day_idx
        ,h.holiday_span_days
        ,table1.real_table_qty as table_qty
        ,gdf.date_attribute
        ,gdf.rest_day_status
        ,base.for3_qty as baseline_for
FROM    coupon_feature c
LEFT JOIN a_base a
ON      a.store_code = c.store_code
AND     a.package_dish_code = c.package_dish_code
AND     a.ds = c.ds
LEFT JOIN weather w
ON      c.store_code = w.store_code
AND     c.ds = w.ds
LEFT JOIN poi p
ON      c.store_code = p.store_code
LEFT JOIN sale_cnt s
ON      c.store_code = s.store_code
AND     c.package_dish_code = s.package_dish_code
AND     c.ds = s.ds
LEFT JOIN is_mark m
ON      c.package_dish_code = m.package_dish_code
LEFT JOIN holiday_imformation h
ON      c.ds = h.ds
left join real_data_sum table1
on table1.store_code = c.store_code and table1.ds = c.ds
left join gdf_imf gdf
on c.ds = gdf.ds
left join base_line_forecast base
on base.store_code = c.store_code
and base.package_dish_code = c.package_dish_code
and base.adb_time = c.ds
WHERE   c.store_code IS NOT NULL
AND     c.package_dish_code IS NOT NULL
AND     c.ds IS NOT NULL
AND     c.store_code <> '\\N'
AND     c.package_dish_code <> '\\N'
AND     c.ds <> '\\N'
)
select a.* ,coupon_template_cnt, purchase_today, verify_today, purchase_today_verified, purchase_yesterday, verify_yesterday, purchase_yesterday_verified, purchase_2d_ago, verify_2d_ago, purchase_2d_ago_verified, purchase_3d, verify_3d, purchase_3d_verified, total_verify, total_unverify, total_purchase, dish_verify_rate, today_verify_purchase_ratio, yesterday_verify_purchase_ratio, verify_purchase_ratio_2d_ago, verify_purchase_ratio_3d, purchase_today_final_verify_rate, purchase_yesterday_final_verify_rate, purchase_2d_ago_final_verify_rate, purchase_3d_final_verify_rate, max_coupon_verify_rate, min_coupon_verify_rate, avg_coupon_verify_rate, purchase_today_share, verify_today_share, purchase_yesterday_share, verify_yesterday_share, purchase_2d_ago_share, verify_2d_ago_share, purchase_3d_share, verify_3d_share, total_purchase_share, total_verify_share, purchase_today_yesterday_diff, verify_today_yesterday_diff, purchase_today_yesterday_growth, verify_today_yesterday_growth, purchase_yesterday_2d_growth, verify_yesterday_2d_growth
from end1 a left join uat.coupon_imf_20260604 b on a.package_dish_code=b.dish_code and a.ds=b.ds;



---
select * from uat.dwd_forecast_dish_package_feature_0608 order by ds DESC ;


---
select * from uat.dwd_forecast_dish_package_feature_0608 
GROUP BY 
;
---
--
SELECT store_code
          ,SUM(forecast_qty) AS forecast_qty
          ,ds AS forecast_date
        FROM alg_prd.ads_forecast_table_evaluation_di
        WHERE ds >= '${bizdate}' 
          AND model = 'final' 
        GROUP BY store_code,ds;

---
SELECT  store_code,
  store_name,
  package_dish_code,
  package_dish_name,
  area_city_id,
  pro_id,
  combo_for_psnnum,
  ds,
  day_of_week,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  coupon_cnt,
  restrict_weekday_cnt,
  restrict_date_cnt,
  has_holiday_rule,
  has_date_rule,
  has_time_period_rule,
  is_available_today,
  available_days,
  no_available_days,
  available_days_rate,
  sold_start_day,
  use_start_day,
  day_weather_code,
  day_air_temperature,
  night_weather_code,
  night_air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights,
  pos_cnt,
  avg_temp,
  diurnal_temp_diff,
  is_bad_weather,
  is_marketing,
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
  table_qty,
  date_attribute,
  rest_day_status,
  baseline_for
from uat.dwd_forecast_dish_package_feature_0604
where store_name is not NULL and is_available_today = 0;

---
SELECT COUNT(1) from uat.dwd_forecast_dish_package_feature_0604;

---
SELECT
    dish_code,
    ds,
    COUNT(*) AS cnt
FROM uat.coupon_imf_20260604
GROUP BY dish_code, ds
HAVING COUNT(*) > 1
LIMIT 100;

--
SELECT
  replace(use_date,'-','') as ds,
  date_attribute,
  rest_day_status
 FROM argo_2.src_ieos_marketing_calendar_df
 WHERE ds = ${bizdate};

 --
 SELECT DAYOFWEEK(TO_DATE('20260523','YYYYMMDD'));

 ---

 select COUNT(1) from(
 SELECT DISTINCT * from uat.dwd_forecast_dish_package_feature_0526);


--
 SELECT  * from uat.dwd_forecast_dish_package_feature_0526
where store_code=127542 and package_dish_code='1000000828' and ds=20260129
;

 --
select store_code,package_dish_code,ds,COUNT(1) from(
 SELECT DISTINCT * from uat.dwd_forecast_dish_package_feature_0526)
GROUP BY  store_code,package_dish_code,ds HAVING COUNT(1)>1;




--- 520 套餐销量
 SELECT  st.dish_code AS package_dish_code
            ,st.dish_name
            ,st.ds
            ,COUNT(DISTINCT st.pos_id) AS pos_cnt
    FROM    edw_prd.dwd_trd_order_di st

    WHERE   st.ds  >${bizdate}
    AND     st.dish_type = '4'
    AND     st.pos_id IN (
                SELECT  pos_id
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE    ds > ${bizdate}
                AND     pay_status = '2'
            ) 
    GROUP BY             st.dish_code,dish_name
             ,st.ds;


---
 SELECT  st.ds
            ,COUNT(DISTINCT st.pos_id) AS pos_cnt
    FROM    edw_prd.dwd_trd_order_di st

    WHERE   st.ds  >${bizdate}
    AND     st.dish_type = '4'
    AND     st.pos_id IN (
                SELECT  pos_id
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE    ds > ${bizdate}
                AND     pay_status = '2'
            ) 
    GROUP BY             st.ds;


---
SELECT *     FROM    alg_prd.ods_store_poi_features_df 
WHERE   ds = '20240710' and store_name='深圳三店';

---
SELECT
  product_name,sold_start_time,sold_ent_time,COUNT(1)
 FROM edw_prd.dwd_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260127'
 GROUP BY   product_name,sold_start_time,sold_ent_time
 order by sold_start_time  desc;

 --
SELECT
  template_id,ds,benefit_name,
  SUM(if(is_hx='Y',1,0)) as count_veri, -- 截至当前核销
  SUM(if(is_hx='N',1,0)) as count_no_veri, -- 截至当前未核销
  COUNT(1) as total_purchase -- 截至当前售出总量
 FROM edw_prd.dwd_mbr_new_coupon_record_df
 WHERE ds = '20260527'  and template_id='h844880031584653312'
  GROUP BY template_id,ds,benefit_name;
-- TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd')


---
  SELECT  poi_id
            ,product_id
            ,product_name
            ,store_code
            ,store_name
            ,item_code
            ,item_name
            ,out_id
            ,sold_start_time
            ,sold_ent_time
            ,use_start_date
            ,use_end_date
            ,update_time
            ,create_time
            ,origin_amount
            ,actual_amount
            ,show_channel
            ,use_date_type
            ,day_duration
            ,can_no_use_date
            ,enable
            ,days_of_week
            ,holidays
            ,date_list
            ,holiday_dates
            ,use_time_type
            ,status
            ,time_period
            ,template_type
            ,dish_code
            ,dish_unicode
            ,dish_show_name
            ,  case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '00:00-07:00[^,]*' then 1
        else 0
    end as is_breakfast,

    case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '10:00-14:00[^,]*' then 1
        else 0
    end as is_lunch,

    case
        when time_period is null or trim(time_period) = '' then 1
        when time_period rlike '22:00-00:00[^,]*' then 1
        else 0
    end as is_night
    FROM    alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    WHERE   ds = ${bizdate}
    AND     template_type = '兑换券'
    AND     dish_code IS NOT NULL and days_of_week is not NULL ;

--
  SELECT  poi_id
            ,product_id
            ,product_name
            ,store_code
            ,store_name
            ,item_code
            ,item_name
            ,out_id
            ,sold_start_time
            ,sold_ent_time
            ,use_start_date
            ,use_end_date
            ,update_time
            ,create_time
            ,origin_amount
            ,actual_amount
            ,show_channel
            ,use_date_type
            ,day_duration
            ,can_no_use_date
            ,enable
            ,days_of_week
            ,holidays
            ,date_list
            ,holiday_dates
            ,use_time_type
            ,status
            ,time_period
            ,template_type
            ,dish_code
            ,dish_unicode
            ,dish_show_name
            , 1 as tag
    FROM    alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    WHERE   ds = 20260320
    AND     template_type = '兑换券' and dish_code like "%900%"
    AND     dish_code IS NOT NULL;
--
SELECT
   coupon_name
 FROM edw_prd.dwd_mbr_new_coupon_record_df
 WHERE ds = '20260601' and template_id in (select out_id  FROM    alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    WHERE   ds > 20260101
    AND     template_type = '兑换券'
    AND     dish_code IS NOT NULL  GROUP BY out_id) GROUP BY coupon_name;


---
with table1 as (
    select
        template_id,
        replace(substr(dateadd(send_time,-8,'hh'),1,10),'-','') as purchase_day,
        send_time,
        replace(substr(dateadd(verifi_time,-8,'hh'),1,10),'-','') as verify_day,
        verifi_time,
        ds,
        is_hx
    from edw_prd.dwd_mbr_new_coupon_record_df
    where ds = '20260602'
      and coupon_name = '单品减至券'
      and template_id = 'h848232353630523392'
)
,
purchase as (
    select
        template_id,
        ds,
        sum(if(purchase_day = ds,1,0)) as purchase_today,
        sum(if(verify_day = ds,1,0)) as verify_today,
        sum(if(purchase_day = to_char(dateadd(to_date(ds,'yyyymmdd'),-1,'dd'),'yyyymmdd'),1,0)) as purchase_yesterday,
        sum(if(verify_day = to_char(dateadd(to_date(ds,'yyyymmdd'),-1,'dd'),'yyyymmdd'),1,0)) as verify_yesterday,
        sum(if(is_hx='Y',1,0)) as count_veri,
        sum(if(is_hx='N',1,0)) as count_no_veri,
        count(1) as total_purchase
    from table1
    group by template_id, ds
)
select *
from purchase
order by purchase_yesterday desc;



---
    select
        *
    from edw_prd.dwd_mbr_new_coupon_record_df
    where ds = '${bizdate}'
      and coupon_name = '单品减至券';

 ---
 drop table if exists uat.coupon_imf_20260604;
 create table uat.coupon_imf_20260604 LIFECYCLE 60 as 
with product_dish_map as (
    select distinct
        out_id,
        dish_code,
        ds
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    where ds >='${Month_2}'
      and template_type = '兑换券'
      and dish_code is not null
),
coupon_base as (
    select
        template_id,
        replace(substr(dateadd(send_time, -8, 'hh'), 1, 10), '-', '') as purchase_day,
        replace(substr(dateadd(verifi_time, -8, 'hh'), 1, 10), '-', '') as verify_day,
        send_time,
        verifi_time,
        ds,
        is_hx
    from edw_prd.dwd_mbr_new_coupon_record_df a
    where ds >= '${Month_2}'
      and coupon_name = '单品减至券' and EXISTS (select 1 from product_dish_map b where a.template_id = b.out_id)
),
coupon_agg as (
    select
        template_id,
        ds,

        sum(if(purchase_day = ds, 1, 0)) as purchase_today,
        sum(if(verify_day = ds, 1, 0)) as verify_today,
        sum(if(purchase_day = ds and is_hx = 'Y', 1, 0)) as purchase_today_verified,

        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), 1, 0)) as purchase_yesterday,
        sum(if(verify_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), 1, 0)) as verify_yesterday,
        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') and is_hx = 'Y', 1, 0)) as purchase_yesterday_verified,

        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), 1, 0)) as purchase_2d_ago,
        sum(if(verify_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), 1, 0)) as verify_2d_ago,
        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and is_hx = 'Y', 1, 0)) as purchase_2d_ago_verified,

        sum(if(purchase_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds, 1, 0)) as purchase_3d,
        sum(if(verify_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds, 1, 0)) as verify_3d,
        sum(if(purchase_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds and is_hx = 'Y', 1, 0)) as purchase_3d_verified,

        sum(if(is_hx = 'Y', 1, 0)) as count_veri,
        sum(if(is_hx = 'N', 1, 0)) as count_no_veri,
        count(1) as total_purchase
    from coupon_base
    group by template_id, ds
),
dish_coupon as (
    select
        m.dish_code,
        c.template_id,
        c.ds,

        c.purchase_today,
        c.verify_today,
        c.purchase_today_verified,

        c.purchase_yesterday,
        c.verify_yesterday,
        c.purchase_yesterday_verified,

        c.purchase_2d_ago,
        c.verify_2d_ago,
        c.purchase_2d_ago_verified,

        c.purchase_3d,
        c.verify_3d,
        c.purchase_3d_verified,

        c.count_veri,
        c.count_no_veri,
        c.total_purchase,
        round(c.count_veri / nullif(c.total_purchase, 0), 4) as coupon_verify_rate
    from coupon_agg c
    left join product_dish_map m
      on c.template_id = m.out_id
     and c.ds = m.ds
),
dish_agg as (
    select
        dish_code,
        ds,
        count(distinct template_id) as coupon_template_cnt,

        sum(purchase_today) as purchase_today,
        sum(verify_today) as verify_today,
        sum(purchase_today_verified) as purchase_today_verified,

        sum(purchase_yesterday) as purchase_yesterday,
        sum(verify_yesterday) as verify_yesterday,
        sum(purchase_yesterday_verified) as purchase_yesterday_verified,

        sum(purchase_2d_ago) as purchase_2d_ago,
        sum(verify_2d_ago) as verify_2d_ago,
        sum(purchase_2d_ago_verified) as purchase_2d_ago_verified,

        sum(purchase_3d) as purchase_3d,
        sum(verify_3d) as verify_3d,
        sum(purchase_3d_verified) as purchase_3d_verified,

        sum(count_veri) as total_verify,
        sum(count_no_veri) as total_unverify,
        sum(total_purchase) as total_purchase,

        round(sum(count_veri) / nullif(sum(total_purchase), 0), 4) as dish_verify_rate,

        round(sum(verify_today) / nullif(sum(purchase_today), 0), 4) as today_verify_purchase_ratio,
        round(sum(verify_yesterday) / nullif(sum(purchase_yesterday), 0), 4) as yesterday_verify_purchase_ratio,
        round(sum(verify_2d_ago) / nullif(sum(purchase_2d_ago), 0), 4) as verify_purchase_ratio_2d_ago,
        round(sum(verify_3d) / nullif(sum(purchase_3d), 0), 4) as verify_purchase_ratio_3d,

        round(sum(purchase_today_verified) / nullif(sum(purchase_today), 0), 4) as purchase_today_final_verify_rate,
        round(sum(purchase_yesterday_verified) / nullif(sum(purchase_yesterday), 0), 4) as purchase_yesterday_final_verify_rate,
        round(sum(purchase_2d_ago_verified) / nullif(sum(purchase_2d_ago), 0), 4) as purchase_2d_ago_final_verify_rate,
        round(sum(purchase_3d_verified) / nullif(sum(purchase_3d), 0), 4) as purchase_3d_final_verify_rate,

        max(coupon_verify_rate) as max_coupon_verify_rate,
        min(coupon_verify_rate) as min_coupon_verify_rate,
        round(avg(coupon_verify_rate), 4) as avg_coupon_verify_rate
    from dish_coupon
    group by dish_code, ds
),
overall_agg as (
    select
        ds,

        sum(purchase_today) as overall_purchase_today,
        sum(verify_today) as overall_verify_today,

        sum(purchase_yesterday) as overall_purchase_yesterday,
        sum(verify_yesterday) as overall_verify_yesterday,

        sum(purchase_2d_ago) as overall_purchase_2d_ago,
        sum(verify_2d_ago) as overall_verify_2d_ago,

        sum(purchase_3d) as overall_purchase_3d,
        sum(verify_3d) as overall_verify_3d,

        sum(total_purchase) as overall_total_purchase,
        sum(total_verify) as overall_total_verify
    from dish_agg
    group by ds
)
select
    d.*,

    round(d.purchase_today / nullif(o.overall_purchase_today, 0), 4) as purchase_today_share,
    round(d.verify_today / nullif(o.overall_verify_today, 0), 4) as verify_today_share,

    round(d.purchase_yesterday / nullif(o.overall_purchase_yesterday, 0), 4) as purchase_yesterday_share,
    round(d.verify_yesterday / nullif(o.overall_verify_yesterday, 0), 4) as verify_yesterday_share,

    round(d.purchase_2d_ago / nullif(o.overall_purchase_2d_ago, 0), 4) as purchase_2d_ago_share,
    round(d.verify_2d_ago / nullif(o.overall_verify_2d_ago, 0), 4) as verify_2d_ago_share,

    round(d.purchase_3d / nullif(o.overall_purchase_3d, 0), 4) as purchase_3d_share,
    round(d.verify_3d / nullif(o.overall_verify_3d, 0), 4) as verify_3d_share,

    round(d.total_purchase / nullif(o.overall_total_purchase, 0), 4) as total_purchase_share,
    round(d.total_verify / nullif(o.overall_total_verify, 0), 4) as total_verify_share,

    d.purchase_today - d.purchase_yesterday as purchase_today_yesterday_diff,
    d.verify_today - d.verify_yesterday as verify_today_yesterday_diff,

    round(d.purchase_today / nullif(d.purchase_yesterday, 0) - 1, 4) as purchase_today_yesterday_growth,
    round(d.verify_today / nullif(d.verify_yesterday, 0) - 1, 4) as verify_today_yesterday_growth,

    round(d.purchase_yesterday / nullif(d.purchase_2d_ago, 0) - 1, 4) as purchase_yesterday_2d_growth,
    round(d.verify_yesterday / nullif(d.verify_2d_ago, 0) - 1, 4) as verify_yesterday_2d_growth

from dish_agg d
left join overall_agg o
  on d.ds = o.ds
order by d.total_purchase desc
;


--
select ds,count(1) from uat.coupon_imf_20260604 group by ds;

---
 select  dish_code
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    where ds = '${bizdate}'
      and template_type = '兑换券' 
      and dish_code is not null  GROUP BY dish_code;


---
  select
        *
    from edw_prd.dwd_mbr_new_coupon_record_df
    where ds = '${bizdate}' and template_id in ('h841638094102753280','h841637948912726016')
      and coupon_name = '单品减至券'  ORDER BY send_time DESC;

---
  select
        *
    from edw_prd.dwd_mbr_new_coupon_record_df
    where ds = '${bizdate}' 
    -- and template_id in ('h841638094102753280','h841637948912726016')
      and coupon_name = '单品减至券' and template_product= '爪爪捞福家庭餐' ORDER BY send_time DESC ;

      
--
 select  *
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    where ds = 20260602
      and template_type = '兑换券' and product_name like "%爪爪捞%" ;

---
SELECT
  poi_id,
  product_id,
  product_name,
  out_id,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  update_time,
  create_time,
  origin_amount,
  actual_amount,
  show_channel,
  use_date_type,
  day_duration,
  can_no_use_date,
  enable,
  days_of_week,
  holidays,
  date_list,
  holiday_dates,
  use_time_type,
  status,
  time_period,
  ds
 FROM edw_prd.dwd_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260602' and out_id='h846819573647224832';



 ---
 SELECT
  id,
  product_id,
  out_id,
  product_name,
  product_type,
  sold_start_time,
  sold_ent_time,
  dy_update_time,
  update_time,
  create_time,
  product_json,
  ds
 FROM udi.src_mbr_marketing_sync_dy_product_df
 WHERE ds = '20260602' and out_id like "%h841638094102753280%";

 ---
select * from uat.dwd_forecast_dish_package_feature_0605;