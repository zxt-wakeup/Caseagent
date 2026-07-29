--odps sql 
--********************************************************************--
--创建时间:2026-03-09 16:08:08
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_store_tk_dish_feature_df(
-- 	    store_code STRING,
-- 	 dish_code STRING,
-- 	 dish STRING,
-- 	 city STRING,
-- 	 province STRING,
-- 	 wk STRING,
-- 	 `type` STRING,
-- 	 dish_type STRING,
-- 	 qty DOUBLE,
-- 	 adb_time STRING,
-- 	 day_weather_code STRING,
-- 	 day_air_temperature STRING,
-- 	 night_weather_code STRING,
-- 	 night_air_temperature STRING,
-- 	 num_residence STRING,
-- 	 num_school INT,
-- 	 num_shopping INT,
-- 	 num_catering INT,
-- 	 num_sights INT,
-- 	 avg_temp DOUBLE,
-- 	 diurnal_temp_diff DOUBLE,
-- 	 is_bad_weather INT
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='菜品预测特征') 
-- LIFECYCLE 365;

---
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dwd_store_tk_dish_feature_df PARTITION(ds='${bizdate}')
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
        WHERE   ds >= ${bizdate_90}
        AND     ds <=${bizdate}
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
        WHERE   ds >= ${bizdate_90}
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
