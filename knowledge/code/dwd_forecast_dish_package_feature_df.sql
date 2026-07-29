

---
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_package_feature_df PARTITION(dayss='${bizdate}')
WITH store_map AS
(
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

coupon_level as (
    select
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        dish_code,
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
        time_period
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df st
        LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where ds >= ${month_2}
      and template_type = '兑换券'
      and dish_code is not null and ds<=${bizdate}
)
,
coupon_feature as (
    select
        store_code,
        dish_code,
        ds,

        min(sold_start_time) as sold_start_time,
        max(sold_ent_time)   as sold_ent_time,
        min(use_start_date)  as use_start_date,
        max(use_end_date)    as use_end_date,

        count(*) as coupon_cnt,

        max(case when show_channel = '线下活动' then 1 else 0 end) as ch_offline,
        max(case when show_channel = '不限制' then 1 else 0 end) as ch_unlimited,
        max(case when show_channel = '仅直播间展示' then 1 else 0 end) as ch_live,
        max(case when show_channel = '直播间+获客卡' then 1 else 0 end) as ch_live_card,

        max(case when use_date_type = '指定日期' then 1 else 0 end) as date_type_fixed,
        max(case when use_date_type = '指定天数' then 1 else 0 end) as date_type_range,

        max(case when use_time_type = '仅限定时间可用' then 1 else 0 end) as time_limited,
        max(case when use_time_type = '全天可用' then 1 else 0 end) as time_all_day,

        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '1') then 1 else 0 end) as avail_mon,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '2') then 1 else 0 end) as avail_tue,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '3') then 1 else 0 end) as avail_wed,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '4') then 1 else 0 end) as avail_thu,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '5') then 1 else 0 end) as avail_fri,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '6') then 1 else 0 end) as avail_sat,
        max(case when days_of_week is null or not array_contains(split(days_of_week, ','), '7') then 1 else 0 end) as avail_sun,

        avg(case when days_of_week is null or trim(days_of_week) = '' then 0 else size(split(days_of_week, ',')) end) as restrict_weekday_cnt,
        avg(case when date_list is null or trim(date_list) = '' then 0 else size(split(date_list, ',')) end) as restrict_date_cnt,

        max(case when holidays is not null and trim(holidays) <> '' then 1 else 0 end) as has_holiday_rule,
        max(case when date_list is not null and trim(date_list) <> '' then 1 else 0 end) as has_date_rule,
        max(case when time_period is not null and trim(time_period) <> '' then 1 else 0 end) as has_time_period_rule

    from coupon_level
    group by
        store_code,
        dish_code,
        ds
),

a_base as (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.store_name,
        st.package_dish_code,
        st.package_dish_name,
        st.dish_code,
        st.dish_unicode,
        st.dish_name,
        st.area_city_id,
        st.pro_id,
        st.combo_for_psnnum,
        st.real_qty,
        st.ds,
        st.day_of_week
    FROM alg_prd.dwd_pg_regularly_task_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where st.ds >= ${month_2}
),

is_mark as (
    select
        package_dish_code,
        if(is_marketing = '是', 1, 0) as is_marketing
    from alg_prd.dwd_forecast_package_marketing_info_hzy_di
    where ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
),

holiday_imformation as (
    select
        date_key as ds,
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
    from alg_prd.dim_date_holiday_feat
),

weather as (
    select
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
        end as day_weather_code,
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
        end as night_weather_code,
        st.night_air_temperature
    from alg_prd.ods_future_weather_week_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where st.ds >= ${month_2}
),

poi as (
    select
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        nvl(st.num_residence, 0) as num_residence,
        if(nvl(st.num_school, 0) >= 1, 1, 0) as num_school,
        if(nvl(st.num_shopping, 0) >= 1, 1, 0) as num_shopping,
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
        end as num_catering,
        case
            when nvl(st.num_sights, 0) = 0 then 0
            when nvl(st.num_sights, 0) = 1 then 1
            when nvl(st.num_sights, 0) = 2 then 2
            when nvl(st.num_sights, 0) = 3 then 3
            when nvl(st.num_sights, 0) = 4 then 4
            when nvl(st.num_sights, 0) >= 5 then 5
            else 0
        end as num_sights
    from alg_prd.ods_store_poi_features_df st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where st.ds = '20240710'
),

sale_cnt as (
    select
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.dish_code as package_dish_code,
        st.ds,
        count(distinct st.pos_id) as pos_cnt
    from edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where st.ds >= ${month_2}
      and st.dish_type = '4'
      and st.pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds >= ${month_2}
              and pay_status = '2'
        )
    group by
        COALESCE(sm.store_new_code, st.store_code),
        st.dish_code,
        st.ds
)
select
    a.*,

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
        when a.day_of_week = 1 and c.avail_mon = 0 then 0
        when a.day_of_week = 2 and c.avail_tue = 0 then 0
        when a.day_of_week = 3 and c.avail_wed = 0 then 0
        when a.day_of_week = 4 and c.avail_thu = 0 then 0
        when a.day_of_week = 5 and c.avail_fri = 0 then 0
        when a.day_of_week = 6 and c.avail_sat = 0 then 0
        when a.day_of_week = 7 and c.avail_sun = 0 then 0
        else 1
    end as is_sale,

    w.day_weather_code,
    w.day_air_temperature,
    w.night_weather_code,
    w.night_air_temperature,

    p.num_residence,
    p.num_school,
    p.num_shopping,
    p.num_catering,
    p.num_sights,

    nvl(s.pos_cnt, 0) as pos_cnt,

    cast((nvl(w.day_air_temperature, 0) + nvl(w.night_air_temperature, 0)) / 2.0 as double) as avg_temp,
    cast(nvl(w.day_air_temperature, 0) - nvl(w.night_air_temperature, 0) as double) as diurnal_temp_diff,
    case
        when w.day_weather_code in ('07', '08', '09', '10', '11', '04') then 1
        else 0
    end as is_bad_weather,

    -- 是否营销品特征
    nvl(m.is_marketing, 0) as is_marketing,

    -- 节日信息特征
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

from a_base a
right join coupon_feature c
    on a.store_code = c.store_code
   and a.package_dish_code = c.dish_code
   and a.ds = c.ds
left join weather w
    on c.store_code = w.store_code
   and c.ds = w.ds
left join poi p
    on c.store_code = p.store_code
left join sale_cnt s
    on c.store_code = s.store_code
   and c.dish_code = s.package_dish_code
   and c.ds = s.ds
left join is_mark m
    on c.dish_code = m.package_dish_code
left join holiday_imformation h
    on c.ds = h.ds
where c.store_code is not null
;

---
--
-- drop table if exists alg_prd.dwd_forecast_dish_package_feature_df;
-- CREATE TABLE IF NOT EXISTS  alg_prd_dev.dwd_forecast_dish_package_feature_df(
-- 	store_code STRING,
-- 	 store_name STRING,
-- 	 package_dish_code STRING,
-- 	 package_dish_name STRING,
-- 	 dish_code STRING,
-- 	 dish_unicode STRING,
-- 	 dish_name STRING,
-- 	 area_city_id STRING,
-- 	 pro_id STRING,
-- 	 combo_for_psnnum STRING,
-- 	 real_qty STRING,
-- 	 ds STRING,
-- 	 day_of_week STRING,
-- 	 sold_start_time DATETIME,
-- 	 sold_ent_time DATETIME,
-- 	 use_start_date DATETIME,
-- 	 use_end_date DATETIME,
-- 	 coupon_cnt BIGINT,
-- 	 ch_offline INT,
-- 	 ch_unlimited INT,
-- 	 ch_live INT,
-- 	 ch_live_card INT,
-- 	 date_type_fixed INT,
-- 	 date_type_range INT,
-- 	 time_limited INT,
-- 	 time_all_day INT,
-- 	 avail_mon INT,
-- 	 avail_tue INT,
-- 	 avail_wed INT,
-- 	 avail_thu INT,
-- 	 avail_fri INT,
-- 	 avail_sat INT,
-- 	 avail_sun INT,
-- 	 restrict_weekday_cnt DOUBLE,
-- 	 restrict_date_cnt DOUBLE,
-- 	 has_holiday_rule INT,
-- 	 has_date_rule INT,
-- 	 has_time_period_rule INT,
-- 	 is_sale INT,
-- 	 day_weather_code STRING,
-- 	 day_air_temperature STRING,
-- 	 night_weather_code STRING,
-- 	 night_air_temperature STRING,
-- 	 num_residence STRING,
-- 	 num_school INT,
-- 	 num_shopping INT,
-- 	 num_catering INT,
-- 	 num_sights INT,
-- 	 pos_cnt BIGINT,
-- 	 avg_temp DOUBLE,
-- 	 diurnal_temp_diff DOUBLE,
-- 	 is_bad_weather INT,
-- 	 is_marketing INT,
-- 	 is_solar_term INT,
-- 	 is_working_day INT,
-- 	 holiday_type INT,
-- 	 other_holiday_type INT,
-- 	 is_holiday INT,
-- 	 is_weekend INT,
-- 	 is_makeup_workday INT,
-- 	 days_to_holiday INT,
-- 	 days_after_holiday INT,
-- 	 is_holiday_lead_1 INT,
-- 	 is_holiday_lead_3 INT,
-- 	 is_holiday_lead_7 INT,
-- 	 is_holiday_lag_1 INT,
-- 	 is_holiday_lag_3 INT,
-- 	 is_holiday_lag_7 INT,
-- 	 holiday_span_day_idx INT,
-- 	 holiday_span_days BIGINT) PARTITIONED BY (dayss STRING) STORED AS aliorc 
-- TBLPROPERTIES ('comment'='活动套餐菜品预测模型特征表');

----
create table uat.dwd_forecast_dish_package_feature_df_0506 as 
SELECT
  store_code,
  store_name,
  package_dish_code,
  package_dish_name,
  dish_code,
  dish_unicode,
  dish_name,
  area_city_id,
  pro_id,
  combo_for_psnnum,
  real_qty,
  ds,
  day_of_week,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  coupon_cnt,
  ch_offline,
  ch_unlimited,
  ch_live,
  ch_live_card,
  date_type_fixed,
  date_type_range,
  time_limited,
  time_all_day,
  avail_mon,
  avail_tue,
  avail_wed,
  avail_thu,
  avail_fri,
  avail_sat,
  avail_sun,
  restrict_weekday_cnt,
  restrict_date_cnt,
  has_holiday_rule,
  has_date_rule,
  has_time_period_rule,
  is_sale,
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
  holiday_span_days
 FROM alg_prd.dwd_forecast_dish_package_feature_df
 WHERE dayss = '20260505';

 ---
select * from 
cmdm.dim_pub_store_basic
where ds = MAX_PT('cmdm.dim_pub_store_basic');

---
 select
        holidays
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df st
    where ds >= ${month_2}
      and template_type = '兑换券'
      and dish_code is not null and ds<=${bizdate}
      GROUP BY holidays;