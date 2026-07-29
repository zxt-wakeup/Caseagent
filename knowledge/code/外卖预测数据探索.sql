SELECT  shop_id
        ,'${bizdate}' AS ds
        ,dish_code
        ,dish_short_code
        ,MAX(dish_name) AS dish_name
        ,sale_manner
        ,dish_type
FROM    alg_prd.src_takeaway_scm_pos_order_consume_di
WHERE   ds <= '${bizdate}'
AND     ds >= '${bizdate_14}'
AND     
EXISTS(
            SELECT  1
            FROM    udi.src_yx_dws_biz_item_status_f_di AS a
            JOIN    cmdm.dim_pub_store_basic AS b --ON a.shop_code = b.sap_store_id
            ON      a.sap_shop_code = b.sap_store_id
            AND     b.ds = MAX_PT('cmdm.dim_pub_store_basic')
            WHERE   a.ds = '${bizdate}' --AND a.state_date = a.ds
            AND     a.shelf_status <> '下架'
            AND     shop_id = b.pos_store_id
            AND     dish_code = item_ipms_code
        ) 
GROUP BY shop_id
         ,dish_code
         ,dish_short_code
         ,sale_manner
         ,dish_type
;

---
SELECT  dish_type
FROM    alg_prd.src_takeaway_scm_pos_order_consume_di
WHERE   ds <= '${bizdate}'
AND     ds >= '${bizdate_14}'
GROUP BY dish_type
;

--- 近104天
CREATE TABLE uat.forecast_future_sales_test0302 AS
SELECT  store_code
        ,dish_code
        ,dish_unicode AS dish
        ,area_city_id AS city
        ,pro_id AS province
        ,day_of_week AS wk
        ,dish_category_code AS type
        ,dish_type
        ,sale_quantity AS qty
        ,ds
FROM    alg_prd.ods_takeaway_forecast_dish_fix_di
WHERE   ds >= 20251201
AND     ds < 20260302
AND     dish_type IS NOT NULL
AND     store_code IS NOT NULL
AND     dish_unicode <> '1'
;

---
--- 时间线拉长
CREATE TABLE uat.forecast_future_sales_test0302_1y AS
SELECT  store_code
        ,dish_code
        ,dish_unicode AS dish
        ,area_city_id AS city
        ,pro_id AS province
        ,day_of_week AS wk
        ,dish_category_code AS type
        ,dish_type
        ,sale_quantity AS qty
        ,ds
FROM    alg_prd.ods_takeaway_forecast_dish_fix_di
WHERE   ds >= 20250101
AND     ds < 20260302
AND     dish_type IS NOT NULL
AND     store_code IS NOT NULL
AND     dish_unicode <> '1'
;

--- 
--- 近104天 加特征
--
CREATE TABLE uat.forecast_future_sales_feat0302_add1 AS
WITH base AS 
(
    SELECT  store_code
            ,dish_code
            ,dish_unicode AS dish
            ,area_city_id AS city
            ,pro_id AS province
            ,day_of_week AS wk
            ,dish_category_code AS type
            ,dish_type
            ,sale_quantity AS qty
            ,ds
    FROM    alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE   ds >= 20251201
    AND     ds < 20260302
    AND     dish_type IS NOT NULL
    AND     store_code IS NOT NULL
    AND     dish_unicode <> '1'
)
,weather AS 
(
    SELECT  store_code
            ,ds
            ,CASE   WHEN day_weather = '雾' THEN '18'
                    WHEN day_weather = '大雨' THEN '09'
                    WHEN day_weather = '中雨' THEN '08'
                    WHEN day_weather = '大暴雨' THEN '11'
                    WHEN day_weather = '阵雨' THEN '03'
                    WHEN day_weather = '多云' THEN '01'
                    WHEN day_weather = '晴' THEN '00'
                    WHEN day_weather = '小雨' THEN '07'
                    WHEN day_weather = '阴' THEN '02'
                    WHEN day_weather = '暴雨' THEN '10'
                    WHEN day_weather = '雷阵雨' THEN '04'
                    ELSE day_weather_code
            END AS day_weather_code
            ,day_air_temperature
            ,CASE   WHEN night_weather = '雾' THEN '18'
                    WHEN night_weather = '大雨' THEN '09'
                    WHEN night_weather = '中雨' THEN '08'
                    WHEN night_weather = '大暴雨' THEN '11'
                    WHEN night_weather = '阵雨' THEN '03'
                    WHEN night_weather = '多云' THEN '01'
                    WHEN night_weather = '晴' THEN '00'
                    WHEN night_weather = '小雨' THEN '07'
                    WHEN night_weather = '阴' THEN '02'
                    WHEN night_weather = '暴雨' THEN '10'
                    WHEN night_weather = '雷阵雨' THEN '04'
                    ELSE night_weather_code
            END AS night_weather_code
            ,night_air_temperature
    FROM    alg_prd.ods_future_weather_week_di
    WHERE   ds >= 20251201
    AND     ds < 20260302
)
,poi AS 
(
    SELECT  store_code
            ,NVL(num_residence,0) AS num_residence
            ,IF(NVL(num_school,0) >= 1,1,0) AS num_school
            ,IF(NVL(num_shopping,0) >= 1,1,0) AS num_shopping
            ,CASE   WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 1
                    WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 2
                    WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 3
                    WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 4
                    WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 5
                    WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 6
                    WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 7
                    WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 8
                    WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 9
                    WHEN NVL(num_catering,0) > 45 THEN 0
                    ELSE 0
            END AS num_catering
            ,CASE   WHEN NVL(num_sights,0) = 0 THEN 0
                    WHEN NVL(num_sights,0) = 1 THEN 1
                    WHEN NVL(num_sights,0) = 2 THEN 2
                    WHEN NVL(num_sights,0) = 3 THEN 3
                    WHEN NVL(num_sights,0) = 4 THEN 4
                    WHEN NVL(num_sights,0) >= 5 THEN 5
                    ELSE 0
            END AS num_sights
    FROM    alg_prd.ods_store_poi_features_df
    WHERE   ds = '20240710'
)SELECT  b.*
        ,w.day_weather_code
        ,w.day_air_temperature
        ,w.night_weather_code
        ,w.night_air_temperature
        ,p.num_residence
        ,p.num_school
        ,p.num_shopping
        ,p.num_catering
        ,p.num_sights
        ,CAST((NVL(w.day_air_temperature,0) + NVL(w.night_air_temperature,0)) / 2.0 AS DOUBLE) AS avg_temp
        ,CAST(NVL(w.day_air_temperature,0) - NVL(w.night_air_temperature,0) AS DOUBLE) AS diurnal_temp_diff
        ,CASE   WHEN w.day_weather_code IN ('07','08','09','10','11','04') THEN 1
                ELSE 0
        END AS is_bad_weather
FROM    base b
LEFT JOIN weather w
ON      b.store_code = w.store_code
AND     b.ds = w.ds
LEFT JOIN poi p
ON      b.store_code = p.store_code
;

--
SELECT  *
FROM    uat.forecast_future_sales_feat0302_add1
;

---
CREATE TABLE uat.forecast_future_sales_test030 AS
SELECT  store_code
        ,dish_code
        ,dish_unicode AS dish
        ,area_city_id AS city
        ,pro_id AS province
        ,day_of_week AS wk
        ,dish_category_code AS type
        ,dish_type
        ,sale_quantity AS qty
        ,ds
FROM    alg_prd.ods_takeaway_forecast_dish_fix_di
WHERE   ds >= 20251201
AND     ds < 20260302
AND     dish_type IS NOT NULL
AND     store_code IS NOT NULL
AND     dish_unicode <> '1'
;

--- date_time为datetime类型，如“2025-02-06 00:00:00”
SELECT REPLACE(SUBSTR(date_time,1,10),'-','') as date_key1,is_solar_term,is_working_day,holiday_type,other_holiday_type 
FROM cmdm.dim_date_ya ;
---


-- 可按需改库名/表名
DROP table  if exists alg_prd.dim_date_holiday_feat;
CREATE TABLE alg_prd.dim_date_holiday_feat AS
WITH base AS (
SELECT
-- 原始日期
to_date(substr(date_time,1,10)) AS dt,
-- 业务key: yyyyMMdd
regexp_replace(substr(date_time,1,10), '-', '') AS date_key,

-- 原始字段
cast(is_solar_term as int) AS is_solar_term,
cast(is_working_day as int) AS is_working_day,
cast(holiday_type as int) AS holiday_type,
cast(other_holiday_type as int) AS other_holiday_type,

-- 节假日定义（可按你们口径调整）
case when nvl(cast(holiday_type as int),0) > 2 then 1 else 0 end AS is_holiday,

-- 周末标记
case when dayofweek(to_date(substr(date_time,1,10))) in (1,7)
then 1 else 0 end AS is_weekend
FROM cmdm.dim_date_ya
),

holiday_grp AS (
SELECT
b.*,
-- 若当天是holiday且前一天不是holiday，则为一段新假期开始
case
when is_holiday = 1
and nvl(lag(is_holiday,1) over(order by dt),0) = 0
then 1 else 0
end as holiday_start_flag
FROM base b
),

holiday_spell AS (
SELECT
hg.*,
-- 连续累加得到每段假期ID；非holiday行该值保留但后续只在holiday行使用
sum(holiday_start_flag) over(order by dt
rows between unbounded preceding and current row) AS holiday_spell_id
FROM holiday_grp hg
),

holiday_range AS (
SELECT
holiday_spell_id,
min(dt) AS holiday_start_dt,
max(dt) AS holiday_end_dt,
count(1) AS holiday_span_days
FROM holiday_spell
WHERE is_holiday = 1
GROUP BY holiday_spell_id
),

nearest_holiday AS (
SELECT
s.*,

-- 最近上一个假期日（含当天若当天是holiday）
max(case when is_holiday = 1 then dt end)
over(order by dt rows between unbounded preceding and current row) AS prev_holiday_dt,

-- 最近下一个假期日（含当天若当天是holiday）
min(case when is_holiday = 1 then dt end)
over(order by dt rows between current row and unbounded following) AS next_holiday_dt
FROM holiday_spell s
)

SELECT
n.date_key,
n.dt,

-- 原始/基础特征
n.is_solar_term,
n.is_working_day,
n.holiday_type,
n.other_holiday_type,
n.is_holiday,
n.is_weekend,
case when n.is_working_day = 1 and n.is_weekend = 1 then 1 else 0 end AS is_makeup_workday,

-- 距离特征
-- 到下一个holiday还有几天（当天若holiday则为0）
datediff(n.next_holiday_dt, n.dt) AS days_to_holiday,
-- 距离上一个holiday过去几天（当天若holiday则为0）
datediff(n.dt, n.prev_holiday_dt) AS days_after_holiday,

-- 节前窗口
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) = 1 then 1 else 0 end AS is_holiday_lead_1,
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) between 1 and 3 then 1 else 0 end AS is_holiday_lead_3,
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) between 1 and 7 then 1 else 0 end AS is_holiday_lead_7,

-- 节后窗口
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) = 1 then 1 else 0 end AS is_holiday_lag_1,
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) between 1 and 3 then 1 else 0 end AS is_holiday_lag_3,
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) between 1 and 7 then 1 else 0 end AS is_holiday_lag_7,

-- 节中位置特征（仅节假日当天有值）
case
when n.is_holiday = 1 then datediff(n.dt, r.holiday_start_dt) + 1
else null
end AS holiday_span_day_idx,
case
when n.is_holiday = 1 then r.holiday_span_days
else null
end AS holiday_span_days

FROM nearest_holiday n
LEFT JOIN holiday_range r
ON n.holiday_spell_id = r.holiday_spell_id
;


--
SELECT * from uat.dim_date_holiday_feat;

---
drop table if EXISTS alg_prd_dev.dwd_store_tk_dish_qty_log_df;
CREATE TABLE IF NOT EXISTS alg_prd.dwd_store_tk_dish_qty_log_df(
    store_code STRING,
    dish_code  STRING,
    dish_unicode       STRING,
    adb_time STRING,
    qty        double,
    calc_log   STRING,
    version    STRING
)
PARTITIONED BY (
    ds STRING,
    model STRING
)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='门店菜品销量计算日志表'
)
LIFECYCLE 365;