--odps sql 
--********************************************************************--
--创建时间:2022-12-07 15:24:58
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-----查看过去一年半以来全国各城市极端天气天数

SELECT a.areacode,area,COUNT(DISTINCT a.ds)
      ,count(distinct CASE WHEN rise_offset = 0 THEN a.ds ELSE NULL END) s0
      ,count(distinct CASE WHEN rise_offset = 1 THEN a.ds ELSE NULL END) s1
      ,count(distinct CASE WHEN rise_offset = 2 THEN a.ds ELSE NULL END) s2
      ,count(distinct CASE WHEN rise_offset = 3 THEN a.ds ELSE NULL END) s3
      ,count(distinct CASE WHEN rise_offset = 4 THEN a.ds ELSE NULL END) s4
      ,count(distinct CASE WHEN decline_offset = 0 THEN a.ds ELSE NULL END) j0
      ,count(distinct CASE WHEN decline_offset = 1 THEN a.ds ELSE NULL END) j1
      ,count(distinct CASE WHEN decline_offset = 2 THEN a.ds ELSE NULL END) j2
      ,count(distinct CASE WHEN decline_offset = 3 THEN a.ds ELSE NULL END) j3
      ,count(distinct CASE WHEN decline_offset = 4 THEN a.ds ELSE NULL END) j4
FROM (
SELECT  
        a.store_code,a.areacode,a.area
        ,CASE 
            WHEN a.day_weather = '雾'     THEN '18'
            WHEN a.day_weather = '大雨'   THEN '09'
            WHEN a.day_weather = '中雨'   THEN '08'
            WHEN a.day_weather = '大暴雨' THEN '11'
            WHEN a.day_weather = '阵雨'   THEN '03'
            WHEN a.day_weather = '多云'   THEN '01'
            WHEN a.day_weather = '晴'     THEN '00'
            WHEN a.day_weather = '小雨'   THEN '07'
            WHEN a.day_weather = '阴'     THEN '02'
            WHEN a.day_weather = '暴雨'   THEN '10'
            WHEN a.day_weather = '雷阵雨' THEN '04'
        ELSE a.day_weather_code END AS weather_code
        ,a.day_air_temperature AS air_temperature
        ,a.ds,'day' AS time_region
        --,IF(a.day_air_temperature - b.day_air_temperature > 0,a.day_air_temperature - b.day_air_temperature,0) AS rise_offset
        --,ABS(IF(a.day_air_temperature - b.day_air_temperature < 0,a.day_air_temperature - b.day_air_temperature,0)) AS decline_offset
        ,CASE WHEN a.day_air_temperature - b.day_air_temperature > 0 AND a.day_air_temperature - b.day_air_temperature <= 5 THEN 1
              WHEN a.day_air_temperature - b.day_air_temperature > 5 AND a.day_air_temperature - b.day_air_temperature <= 10 THEN 2
              WHEN a.day_air_temperature - b.day_air_temperature > 10 AND a.day_air_temperature - b.day_air_temperature <= 15 THEN 3
              WHEN a.day_air_temperature - b.day_air_temperature > 15 THEN 4
        ELSE 0 END AS rise_offset
        ,CASE WHEN a.day_air_temperature - b.day_air_temperature < 0 AND a.day_air_temperature - b.day_air_temperature >= -5 THEN 1
              WHEN a.day_air_temperature - b.day_air_temperature < -5 AND a.day_air_temperature - b.day_air_temperature >= -10 THEN 2
              WHEN a.day_air_temperature - b.day_air_temperature < -10 AND a.day_air_temperature - b.day_air_temperature >= -15 THEN 3
              WHEN a.day_air_temperature - b.day_air_temperature < -15 THEN 4
        ELSE 0 END AS decline_offset
    FROM alg_prd.ods_future_weather_week_di AS a
    LEFT JOIN alg_prd.ods_future_weather_week_di AS b
         ON a.store_code = b.store_code
        AND b.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
    WHERE a.ds <= '${bizdate}'
) a
group by a.areacode,area
;

-----挑出极端天气营业前后营业桌数销量
SELECT a.areacode
      ,a.area
      ,a.ds
      ,a.rise_offset
      ,a.decline_offset
      ,a.store_code
      ,a.air_temperature
      ,a.air_temperature_b
      ,a.air_temperature - a.air_temperature_b
      ,qty1
      ,qty2
FROM (
SELECT  
        a.store_code,a.areacode,a.area
        ,CASE 
            WHEN a.day_weather = '雾'     THEN '18'
            WHEN a.day_weather = '大雨'   THEN '09'
            WHEN a.day_weather = '中雨'   THEN '08'
            WHEN a.day_weather = '大暴雨' THEN '11'
            WHEN a.day_weather = '阵雨'   THEN '03'
            WHEN a.day_weather = '多云'   THEN '01'
            WHEN a.day_weather = '晴'     THEN '00'
            WHEN a.day_weather = '小雨'   THEN '07'
            WHEN a.day_weather = '阴'     THEN '02'
            WHEN a.day_weather = '暴雨'   THEN '10'
            WHEN a.day_weather = '雷阵雨' THEN '04'
        ELSE a.day_weather_code END AS weather_code
        ,a.day_air_temperature AS air_temperature
        ,b.day_air_temperature AS air_temperature_b
        ,a.ds,'day' AS time_region
        ,d1.real_qty AS qty1
        ,d2.real_qty AS qty2
        --,IF(a.day_air_temperature - b.day_air_temperature > 0,a.day_air_temperature - b.day_air_temperature,0) AS rise_offset
        --,ABS(IF(a.day_air_temperature - b.day_air_temperature < 0,a.day_air_temperature - b.day_air_temperature,0)) AS decline_offset
        ,CASE WHEN a.day_air_temperature - b.day_air_temperature > 0 AND a.day_air_temperature - b.day_air_temperature <= 5 THEN 1
              WHEN a.day_air_temperature - b.day_air_temperature > 5 AND a.day_air_temperature - b.day_air_temperature <= 10 THEN 2
              WHEN a.day_air_temperature - b.day_air_temperature > 10 AND a.day_air_temperature - b.day_air_temperature <= 15 THEN 3
              WHEN a.day_air_temperature - b.day_air_temperature > 15 THEN 4
        ELSE 0 END AS rise_offset
        ,CASE WHEN a.day_air_temperature - b.day_air_temperature < 0 AND a.day_air_temperature - b.day_air_temperature >= -5 THEN 1
              WHEN a.day_air_temperature - b.day_air_temperature < -5 AND a.day_air_temperature - b.day_air_temperature >= -10 THEN 2
              WHEN a.day_air_temperature - b.day_air_temperature < -10 AND a.day_air_temperature - b.day_air_temperature >= -15 THEN 3
              WHEN a.day_air_temperature - b.day_air_temperature < -15 THEN 4
        ELSE 0 END AS decline_offset
    FROM alg_prd.ods_future_weather_week_di AS a
    LEFT JOIN (select * from alg_prd.ods_forecast_sale_table_basedata_di WHERE ds <= '${bizdate}') d1
         ON a.store_code = d1.store_code
        AND d1.time_region = 'day'
        AND a.ds = d1.ds
    LEFT JOIN (select * from alg_prd.ods_forecast_sale_table_basedata_di WHERE ds <= '${bizdate}') d2
         ON a.store_code = d2.store_code
        AND d2.time_region = 'day'
        AND d2.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
    LEFT JOIN alg_prd.ods_future_weather_week_di AS b
         ON a.store_code = b.store_code
        AND b.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
    WHERE a.ds <= '${bizdate}'
) a
WHERE decline_offset = 4
;




----------------------------
--样本数据注释：20210601至今，温差超15度，均营业且大于5桌，样本总量3563
--3563样本数据中有2218上升数据
--2218店均上升56%
--1345店均下降24.3%
--
--
--10度及以下样本2299，上升1397
--1397店均上升33%
--902店均下降23%
--
--
--5度及以下样本934，上升612
--612店均上升35.5%
--322店均下降19.4%
--
--0度及以下样本264，上升147
--147店均上升34.8%
--117店均下降22.3%
--
---------------------------------------------
SELECT a.ds
      ,a.decline_offset
      ,a.store_code
FROM (
SELECT   a.store_code
        ,a.ds
        ,CASE WHEN a.day_air_temperature - b.day_air_temperature < 0 AND a.day_air_temperature - b.day_air_temperature >= -5 THEN 1
              WHEN a.day_air_temperature - b.day_air_temperature < -5 AND a.day_air_temperature - b.day_air_temperature >= -10 THEN 2
              WHEN a.day_air_temperature - b.day_air_temperature < -10 AND a.day_air_temperature - b.day_air_temperature >= -15 THEN 3
              WHEN a.day_air_temperature - b.day_air_temperature < -15 THEN 4
        ELSE 0 END AS decline_offset
    FROM alg_prd.ods_future_weather_week_di AS a
    LEFT JOIN alg_prd.ods_future_weather_week_di AS b
         ON a.store_code = b.store_code
        AND b.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
    WHERE a.ds <= '${bizdate}'
) a
WHERE decline_offset = 4
;










select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'lgbm'
AND ds = '20221202'  
    GROUP BY store_code,adb_time
    ) a
    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221202'
              AND ds = 20221130
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;


select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'lgbm'
AND ds = '20221202'  
    GROUP BY store_code,adb_time
    ) a
LEFT JOIN (SELECT a.store_code,IF(NVL(b.forecast_qty,0) > 0,b.forecast_qty,a.forecast_qty) AS forecast_qty
        FROM (SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty
            FROM 
                alg_prd.ads_forecast_table_evaluation_di 
        WHERE MODEL = 'lgbm'
        AND ds = '20221202'  
            GROUP BY store_code,adb_time) a
        LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221202'
              AND ds = 20221130
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
            ) b
    ON a.store_code = b.store_code 
group by adb_time
;

