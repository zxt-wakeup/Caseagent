--odps sql 
--********************************************************************--
--创建时间:2026-05-20 15:15:35
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- set odps.sql.type.system.odps2 = true;


-- drop table if exists argo_2_dev.future_weather_dish_forecast_di;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.future_weather_dish_forecast_di(
--        store_code STRING,
-- 	 areacode STRING,
-- 	 day_weather_code STRING,
-- 	 day_air_temperature STRING,
-- 	 night_weather_code STRING,
-- 	 night_air_temperature STRING,
--      ds STRING
-- )
-- PARTITIONED BY (dss STRING)
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='未来天气特征');


INSERT OVERWRITE TABLE argo_2_dev.future_weather_dish_forecast_di PARTITION(dss=${bizdate})
  SELECT  store_code
        ,areacode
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
        ,ds
FROM    alg_prd.ods_future_weather_week_di
WHERE   ds >= ${bizdate_minus_10};

--
SELECT
  store_code,
  areacode,
  day_weather_code,
  day_air_temperature,
  night_weather_code,
  night_air_temperature,
  ds,
  dss
 FROM argo_2.future_weather_dish_forecast_di
 WHERE dss = '20260519';