--odps sql 
--********************************************************************--
--创建时间:2022-09-16 10:20:52
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--天气特征表
SELECT
  areacode,
  area,
  daytime
 FROM alg_prd.ods_future_weather_info_di a
 WHERE ds = '20220916' 
 AND daytime IN ('20220917','20220918','20220919','20220920','20220921','20220922')
 group by areacode,
  area,
  daytime
 ;
--
SELECT a.store_code --门店id
      ,a.areacode  --城市编码
      ,b.area      --城市名称
      ,b.daytime --预测时间
      ,b.day_wind_direction --白天风向
      ,b.day_wind_power     --白天风力
      ,b.day_weather_code   --白天天气编码
      ,b.day_weather      --白天天气
      ,b.day_air_temperature    --白天气温
      ,b.night_wind_direction   --晚上风向
      ,b.night_wind_power       --晚上风力
      ,b.night_weather_code     --晚上天气编码
      ,b.night_weather        --晚上天气
      ,b.night_air_temperature  --晚上气温
      ,GETDATE() AS etl_time
      ,b.daytime  --动态分区
FROM alg_prd.ods_weather_store_city_baseinfo_di a 
LEFT JOIN alg_prd.ods_future_weather_info_di b
ON a.areacode = b.areacode
AND b.ds = '${daydate}'
AND b.daytime > '${daydate}'
AND b.daytime <= '${daydate_7}'
WHERE a.ds = replace(date_sub(to_date('${daydate}','yyyymmdd'),dayofmonth(to_date('${daydate}','yyyymmdd'))),'-','')
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_future_weather_week_di
(
    store_code               STRING COMMENT '门店id',
    areacode              STRING COMMENT '城市编码',
    area                  STRING COMMENT '地区名称',
    daytime               STRING COMMENT '预报时间',
    day_wind_direction    STRING COMMENT '白天风向',
    day_wind_power        STRING COMMENT '白天风力',
    day_weather_code      STRING COMMENT '白天天气编码',
    day_weather           STRING COMMENT '白天天气',
    day_air_temperature   STRING COMMENT '白天气温',
    night_wind_direction  STRING COMMENT '晚上风向',
    night_wind_power      STRING COMMENT '晚上风力',
    night_weather_code    STRING COMMENT '晚上天气编码',
    night_weather         STRING COMMENT '晚上天气',
    night_air_temperature STRING COMMENT '晚上气温',
    etl_time              STRING COMMENT '数据写入时间'
) 
COMMENT '门店未来一周天气预报'
PARTITIONED BY
(
    ds                    STRING
);



--poi
SELECT store_code,store_name
,IF(ROUND(NVL(num_residence,0)/10,1)>=1,1,ROUND(NVL(num_residence,0)/10,1)) AS num_residence --住宅
,IF(NVL(num_school,0)>=1,1,0) AS num_school --学校
,IF(NVL(num_shopping,0)>=1,1,0) AS num_shopping --购物
,CASE 
    WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 0.1
    WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 0.2
    WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 0.3
    WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 0.4
    WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 0.5
    WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 0.6
    WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 0.7
    WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 0.8
    WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 0.9
    WHEN NVL(num_catering,0) > 45 THEN 1
    ELSE 0 END AS num_catering --餐饮
,CASE 
    WHEN NVL(num_sights,0) = 0 THEN 0
    WHEN NVL(num_sights,0) = 1 THEN 0.2
    WHEN NVL(num_sights,0) = 2  THEN 0.4
    WHEN NVL(num_sights,0) = 3  THEN 0.6
    WHEN NVL(num_sights,0) = 4  THEN 0.8
    WHEN NVL(num_sights,0) >= 5  THEN 1
    ELSE 0 END AS num_sights --风景名胜
FROM alg_prd.ods_store_poi_features_df
WHERE ds = '20220919'
;

--天气
SELECT
   store_code
  ,areacode
  ,day_weather_code
  ,day_air_temperature
  ,night_weather_code
  ,night_air_temperature
  ,ds
 FROM alg_prd.ods_future_weather_week_di
 WHERE ds = '20220920' 
;


 SELECT
  a.store_code,
  a.area_city_id,  
  CASE WHEN a.area_level = '一线城市' THEN 'a'
     WHEN a.area_level = '新一线城市' THEN 'b'
     WHEN a.area_level = '二线城市' THEN 'c'
     WHEN a.area_level = '三线城市' THEN 'd'
     WHEN a.area_level = '四线城市' THEN 'e'
     WHEN a.area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level,
  a.pro_id,
  a.mj,
  a.dish_type_children_code,
  a.day_of_week,
  a.adb_time,
  w.day_weather_code,     --白天天气编码
  w.day_air_temperature,  --白天温度
  w.night_weather_code,   --夜晚天气编码
  w.night_air_temperature, --夜晚温度
  p.num_residence,  --住宅
  p.num_school,     --学校
  p.num_shopping,   --购物
  p.num_catering,   --餐饮
  p.num_sights,     --风景名胜
  cast(nvl(a.qty,0) as string) as qty
FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
  LEFT JOIN (SELECT  store_code
                    ,areacode
                    ,CASE 
                      WHEN day_weather = '雾'     THEN '18'
                      WHEN day_weather = '大雨'   THEN '09'
                      WHEN day_weather = '中雨'   THEN '08'
                      WHEN day_weather = '大暴雨' THEN '11'
                      WHEN day_weather = '阵雨'   THEN '03'
                      WHEN day_weather = '多云'   THEN '01'
                      WHEN day_weather = '晴'     THEN '00'
                      WHEN day_weather = '小雨'   THEN '07'
                      WHEN day_weather = '阴'     THEN '02'
                      WHEN day_weather = '暴雨'   THEN '10'
                      WHEN day_weather = '雷阵雨' THEN '04'
                      ELSE day_weather_code END AS day_weather_code
                    ,day_air_temperature                    
                    ,CASE 
                      WHEN night_weather = '雾'     THEN '18'
                      WHEN night_weather = '大雨'   THEN '09'
                      WHEN night_weather = '中雨'   THEN '08'
                      WHEN night_weather = '大暴雨' THEN '11'
                      WHEN night_weather = '阵雨'   THEN '03'
                      WHEN night_weather = '多云'   THEN '01'
                      WHEN night_weather = '晴'     THEN '00'
                      WHEN night_weather = '小雨'   THEN '07'
                      WHEN night_weather = '阴'     THEN '02'
                      WHEN night_weather = '暴雨'   THEN '10'
                      WHEN night_weather = '雷阵雨' THEN '04'
                      ELSE night_weather_code END AS night_weather_code
                    ,night_air_temperature
                    ,ds
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds <= 20220910 ) w
     ON a.store_code = w.store_code
    AND a.ds = w.ds
  LEFT JOIN (SELECT store_code
              ,IF(ROUND(NVL(num_residence,0)/10,1)>=1,1,ROUND(NVL(num_residence,0)/10,1)) AS num_residence --住宅
              ,IF(NVL(num_school,0)>=1,1,0) AS num_school --学校
              ,IF(NVL(num_shopping,0)>=1,1,0) AS num_shopping --购物
              ,CASE 
                  WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 0.1
                  WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 0.2
                  WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 0.3
                  WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 0.4
                  WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 0.5
                  WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 0.6
                  WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 0.7
                  WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 0.8
                  WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 0.9
                  WHEN NVL(num_catering,0) > 45 THEN 1
                  ELSE 0 END AS num_catering --餐饮
              ,CASE 
                  WHEN NVL(num_sights,0) = 0 THEN 0
                  WHEN NVL(num_sights,0) = 1 THEN 0.2
                  WHEN NVL(num_sights,0) = 2  THEN 0.4
                  WHEN NVL(num_sights,0) = 3  THEN 0.6
                  WHEN NVL(num_sights,0) = 4  THEN 0.8
                  WHEN NVL(num_sights,0) >= 5  THEN 1
                  ELSE 0 END AS num_sights --风景名胜
              FROM alg_prd.ods_store_poi_features_df
              WHERE ds = '20220919') p
    ON a.store_code = p.store_code
WHERE a.ds <= 20220910
AND a.store_code = '100644'
 order by a.store_code,a.dish_type_children_code,a.ds 
;



SELECT  store_code
                    ,areacode
                    ,CASE 
                      WHEN day_weather = '雾'     THEN '18'
                      WHEN day_weather = '大雨'   THEN '09'
                      WHEN day_weather = '中雨'   THEN '08'
                      WHEN day_weather = '大暴雨' THEN '11'
                      WHEN day_weather = '阵雨'   THEN '03'
                      WHEN day_weather = '多云'   THEN '01'
                      WHEN day_weather = '晴'     THEN '00'
                      WHEN day_weather = '小雨'   THEN '07'
                      WHEN day_weather = '阴'     THEN '02'
                      WHEN day_weather = '暴雨'   THEN '10'
                      WHEN day_weather = '雷阵雨' THEN '04'
                      ELSE day_weather_code END AS day_weather_code
                    ,day_air_temperature                    
                    ,CASE 
                      WHEN night_weather = '雾'     THEN '18'
                      WHEN night_weather = '大雨'   THEN '09'
                      WHEN night_weather = '中雨'   THEN '08'
                      WHEN night_weather = '大暴雨' THEN '11'
                      WHEN night_weather = '阵雨'   THEN '03'
                      WHEN night_weather = '多云'   THEN '01'
                      WHEN night_weather = '晴'     THEN '00'
                      WHEN night_weather = '小雨'   THEN '07'
                      WHEN night_weather = '阴'     THEN '02'
                      WHEN night_weather = '暴雨'   THEN '10'
                      WHEN night_weather = '雷阵雨' THEN '04'
                      ELSE night_weather_code END AS night_weather_code
                    ,night_air_temperature
                    ,ds
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds > '20220910'
                  AND ds <= '20220917'


SELECT * FROM alg_prd.ads_forecast_table_evaluation_di where ds = 20220919
and store_code = '123604';


SELECT * FROM alg_prd.ods_forecast_sale_table_basedata_fix_di
 where ds = 20220919
and store_code = '123604';

SELECT * FROM alg_prd.dwd_forecast_table_model_di
 where ds = 20220919
 AND source = 'hw'
and store_code = '123604';





---准确率
select  adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds in ('20220912','20220913','20220914','20220916','20220917','20220918','20220919')
AND dish_type_children_code NOT IN ('1301','4567','4568','199999') 
group by adb_time


---准确率
select AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'hw'
AND ds in ('20220913','20220914','20220916','20220917','20220918','20220919')
AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  



SELECT  CASE WHEN day_air_temperature <= -20 THEN 1
            WHEN day_air_temperature > -20 AND day_air_temperature <= -15 THEN 2
            WHEN day_air_temperature > -15 AND day_air_temperature <= -10 THEN 3
            WHEN day_air_temperature > -10 AND day_air_temperature <= -5 THEN 4
            WHEN day_air_temperature > -5 AND day_air_temperature <= 0 THEN 5
            WHEN day_air_temperature > 0 AND day_air_temperature <= 5 THEN 6
            WHEN day_air_temperature > 5 AND day_air_temperature <= 10 THEN 7
            WHEN day_air_temperature > 10 AND day_air_temperature <= 15 THEN 8
            WHEN day_air_temperature > 15 AND day_air_temperature <= 20 THEN 9
            WHEN day_air_temperature > 20 AND day_air_temperature <= 25 THEN 10
            WHEN day_air_temperature > 25 AND day_air_temperature <= 30 THEN 11
            WHEN day_air_temperature > 30 AND day_air_temperature <= 35 THEN 12
            WHEN day_air_temperature > 35 THEN 13
            ELSE 0 END AS day_air_temperature,count(1)
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds <= '${bizdate}'
group by CASE WHEN day_air_temperature <= -20 THEN 1
            WHEN day_air_temperature > -20 AND day_air_temperature <= -15 THEN 2
            WHEN day_air_temperature > -15 AND day_air_temperature <= -10 THEN 3
            WHEN day_air_temperature > -10 AND day_air_temperature <= -5 THEN 4
            WHEN day_air_temperature > -5 AND day_air_temperature <= 0 THEN 5
            WHEN day_air_temperature > 0 AND day_air_temperature <= 5 THEN 6
            WHEN day_air_temperature > 5 AND day_air_temperature <= 10 THEN 7
            WHEN day_air_temperature > 10 AND day_air_temperature <= 15 THEN 8
            WHEN day_air_temperature > 15 AND day_air_temperature <= 20 THEN 9
            WHEN day_air_temperature > 20 AND day_air_temperature <= 25 THEN 10
            WHEN day_air_temperature > 25 AND day_air_temperature <= 30 THEN 11
            WHEN day_air_temperature > 30 AND day_air_temperature <= 35 THEN 12
            WHEN day_air_temperature > 35 THEN 13
            ELSE 0 END;



SELECT  CASE WHEN night_air_temperature <= -30 THEN 1
            WHEN night_air_temperature > -30 AND night_air_temperature <= -25 THEN 2
            WHEN night_air_temperature > -25 AND night_air_temperature <= -20 THEN 3
            WHEN night_air_temperature > -20 AND night_air_temperature <= -15 THEN 4
            WHEN night_air_temperature > -15 AND night_air_temperature <= -10 THEN 5
            WHEN night_air_temperature > -10 AND night_air_temperature <= -5 THEN 6
            WHEN night_air_temperature > -5 AND night_air_temperature <= 0 THEN 7
            WHEN night_air_temperature > 0 AND night_air_temperature <= 5 THEN 8
            WHEN night_air_temperature > 5 AND night_air_temperature <= 10 THEN 9
            WHEN night_air_temperature > 10 AND night_air_temperature <= 15 THEN 10
            WHEN night_air_temperature > 15 AND night_air_temperature <= 20 THEN 11
            WHEN night_air_temperature > 20 AND night_air_temperature <= 25 THEN 12
            WHEN night_air_temperature > 25 AND night_air_temperature <= 30 THEN 13
            WHEN night_air_temperature > 30 THEN 14
            ELSE 0 END AS night_air_temperature,count(1)
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds <= '${bizdate}'
group by CASE WHEN night_air_temperature <= -30 THEN 1
            WHEN night_air_temperature > -30 AND night_air_temperature <= -25 THEN 2
            WHEN night_air_temperature > -25 AND night_air_temperature <= -20 THEN 3
            WHEN night_air_temperature > -20 AND night_air_temperature <= -15 THEN 4
            WHEN night_air_temperature > -15 AND night_air_temperature <= -10 THEN 5
            WHEN night_air_temperature > -10 AND night_air_temperature <= -5 THEN 6
            WHEN night_air_temperature > -5 AND night_air_temperature <= 0 THEN 7
            WHEN night_air_temperature > 0 AND night_air_temperature <= 5 THEN 8
            WHEN night_air_temperature > 5 AND night_air_temperature <= 10 THEN 9
            WHEN night_air_temperature > 10 AND night_air_temperature <= 15 THEN 10
            WHEN night_air_temperature > 15 AND night_air_temperature <= 20 THEN 11
            WHEN night_air_temperature > 20 AND night_air_temperature <= 25 THEN 12
            WHEN night_air_temperature > 25 AND night_air_temperature <= 30 THEN 13
            WHEN night_air_temperature > 30 THEN 14
            ELSE 0 END;