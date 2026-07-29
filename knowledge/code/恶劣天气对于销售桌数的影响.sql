
WITH tb AS (    
        SELECT store_code,ds
            ,IF(day_weather_code IN ('11','12','17','20','24') 
                    OR night_weather_code IN ('11','12','17','20','24')
                ,1,0) AS weather_code
            ,IF(day_weather_code IN ('11','12','17','20','24') 
                    OR night_weather_code IN ('11','12','17','20','24')
                ,'恶劣天气','非恶劣天气') AS weather_name
            ,COUNT(1)
        FROM alg_prd.ods_future_weather_week_di
        WHERE ds >= 20230101
        GROUP BY store_code,ds
                ,IF(day_weather_code IN ('11','12','17','20','24') 
                    OR night_weather_code IN ('11','12','17','20','24')
                    ,1,0) 
            ,IF(day_weather_code IN ('11','12','17','20','24') 
                   OR night_weather_code IN ('11','12','17','20','24')
                ,'恶劣天气','非恶劣天气')
),tb2 AS (    
        SELECT store_code,ds
            ,CASE WHEN day_weather_code = '11' OR night_weather_code = '11'  THEN '11'
                  WHEN day_weather_code = '12' OR night_weather_code = '12'  THEN '12'
                  WHEN day_weather_code = '17' OR night_weather_code = '17'  THEN '17'
                  WHEN day_weather_code = '20' OR night_weather_code = '20'  THEN '20'
                  WHEN day_weather_code = '24' OR night_weather_code = '24'  THEN '24'
              ELSE day_weather_code END AS weather_code
            ,CASE WHEN day_weather_code = '11' OR night_weather_code = '11'  THEN '大暴雨'
                  WHEN day_weather_code = '12' OR night_weather_code = '12'  THEN '特大暴雨'
                  WHEN day_weather_code = '17' OR night_weather_code = '17'  THEN '暴雪'
                  WHEN day_weather_code = '20' OR night_weather_code = '20'  THEN '沙尘暴'
                  WHEN day_weather_code = '24' OR night_weather_code = '24'  THEN '暴雨到大暴雨'
              ELSE day_weather END AS weather_name
        FROM alg_prd.ods_future_weather_week_di
        WHERE ds >= 20230101
        GROUP BY store_code,ds
            ,CASE WHEN day_weather_code = '11' OR night_weather_code = '11'  THEN '11'
                  WHEN day_weather_code = '12' OR night_weather_code = '12'  THEN '12'
                  WHEN day_weather_code = '17' OR night_weather_code = '17'  THEN '17'
                  WHEN day_weather_code = '20' OR night_weather_code = '20'  THEN '20'
                  WHEN day_weather_code = '24' OR night_weather_code = '24'  THEN '24'
              ELSE day_weather_code END
            ,CASE WHEN day_weather_code = '11' OR night_weather_code = '11'  THEN '大暴雨'
                  WHEN day_weather_code = '12' OR night_weather_code = '12'  THEN '特大暴雨'
                  WHEN day_weather_code = '17' OR night_weather_code = '17'  THEN '暴雪'
                  WHEN day_weather_code = '20' OR night_weather_code = '20'  THEN '沙尘暴'
                  WHEN day_weather_code = '24' OR night_weather_code = '24'  THEN '暴雨到大暴雨'
              ELSE day_weather END
)
SELECT weather_code,weather_name,count(distinct a.store_code)
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN tb2
      ON a.store_code = tb2.store_code
     AND a.ds = tb2.ds
WHERE a.ds >= 20230201
  AND a.ds <= 20240731
  AND model = 'final'
  AND calc_date_t = 0 
GROUP BY weather_code,weather_name
;





------相同日期
WITH jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
            FROM cmdm.dim_date_ya
            WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
            )
,ls AS (
    SELECT b.store_code
        ,b.time_region
        ,a.forecast_qty
        ,b.real_qty
        ,CASE 
            WHEN b.ds NOT IN (SELECT adb_time FROM jq)
            AND TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1 --今日工作日明日工作日
            WHEN b.ds NOT IN (SELECT adb_time FROM jq)
            AND TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2 --今日工作日明日节假日
            WHEN b.ds IN (SELECT adb_time FROM jq)
            AND TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3 --今日节假日明日工作日
            WHEN b.ds IN (SELECT adb_time FROM jq)
            AND TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4 --今日节假日明日节假日
        ELSE NULL END AS date_type
        ,WEEKDAY(TO_DATE(b.ds,'yyyymmdd')) AS week_day     --星期
        ,b.ds
        ,IF(b.time_region = 'day',day_wind_direction,night_wind_direction) AS wind_direction --风向
        ,IF(b.time_region = 'day',day_wind_power,night_wind_power) AS wind_power  --风力
        ,IF(b.time_region = 'day',day_weather_code,night_weather_code) AS weather_code  --天气编码
        ,IF(b.time_region = 'day',day_weather,night_weather) AS weather  --天气
        ,IF(b.time_region = 'day',day_air_temperature,night_air_temperature) AS air_temperature  --气温
    FROM alg_prd.ods_forecast_sale_table_basedata_fix_di AS b
    JOIN alg_prd.ads_forecast_table_evaluation_all_di AS a
    ON a.ds = b.ds
    AND a.store_code = b.store_code
    AND a.time_region = b.time_region
    AND a.model = 'lgbm'
    AND a.calc_date_t = 0 
    LEFT JOIN alg_prd.ods_future_weather_week_di AS t1
        ON b.ds = t1.ds
        AND b.store_code = t1.store_code
    WHERE b.ds >= 20230201
      AND b.ds <= 20230801
      AND b.ds NOT IN ('20230308')
    AND b.cycle='1'
    --AND b.store_code = '119571'
    AND b.real_qty > 30
)
,ls_1 AS (SELECT store_code
                ,time_region
                ,forecast_qty
                ,real_qty
                ,date_type
                ,week_day     --星期
                ,ds
                ,wind_direction --风向
                ,wind_power  --风力
                ,weather_code  --天气编码
                ,weather  --天气
                ,air_temperature  --气温
                ,row_number() OVER (PARTITION BY store_code,time_region,week_day ORDER BY ds ASC) AS rn
            FROM ls  
)
SELECT-- a.store_code
      --,a.time_region
      --,a.forecast_qty
      --,a.real_qty
      --,b.real_qty
      --,c.real_qty
      --,(b.real_qty - a.real_qty)/b.real_qty AS ro_2
      --,(c.real_qty - a.real_qty)/c.real_qty AS ro_3
      --,a.date_type
      --,a.week_day     --星期
      --,a.ds
      --,a.wind_direction --风向
      --,a.wind_power  --风力
      --,a.weather_code  --天气编码
      --,a.weather  --天气
      --,a.air_temperature  --气温
      a.time_region
      --,a.wind_power
      ,a.weather
      ,COUNT(1) AS "涉及店日"  
      ,1   
    
    ,SUM(IF(b.real_qty>a.real_qty,b.real_qty-a.real_qty,0))/SUM(a.real_qty) AS pdr2
    ,SUM(IF(b.real_qty<a.real_qty,a.real_qty-b.real_qty,0))/SUM(a.real_qty) AS ndr2
    ,SUM(ABS(a.real_qty-b.real_qty))/SUM(a.real_qty) AS ddr2
    
    ,SUM(IF(c.real_qty>a.real_qty,c.real_qty-a.real_qty,0))/SUM(a.real_qty) AS pdr2
    ,SUM(IF(c.real_qty<a.real_qty,a.real_qty-c.real_qty,0))/SUM(a.real_qty) AS ndr2
    ,SUM(ABS(a.real_qty-c.real_qty))/SUM(a.real_qty) AS ddr2

FROM ls_1 AS a
JOIN ls_1 AS b
       ON a.store_code = b.store_code
      AND a.time_region = b.time_region
      AND a.week_day = b.week_day
      AND b.rn = a.rn - 1
JOIN ls_1 AS c
       ON a.store_code = c.store_code
      AND a.time_region = c.time_region
      AND a.week_day = c.week_day
      AND c.rn = a.rn + 1
--WHERE ABS((b.real_qty - a.real_qty)/b.real_qty) > 0.5
--  AND ABS((c.real_qty - a.real_qty)/c.real_qty) > 0.5
AND a.real_qty > 0
AND b.real_qty > 0
AND c.real_qty > 0
AND ((c.real_qty > a.real_qty AND b.real_qty > a.real_qty ) OR (c.real_qty < a.real_qty AND b.real_qty < a.real_qty ))
GROUP BY a.time_region
--,a.wind_power
,a.weather
;

SELECT
  *
 FROM alg_prd.dwd_forecast_dish_psd_di
 WHERE ds = '20240801' 
 AND material_code = '4042188'
 AND store_code = '121069';




SELECT  night_wind_direction,COUNT(1)
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}'
GROUP BY night_wind_direction






WITH
weather AS  
    (
SELECT  
        store_code
        ,areacode 
        ,NVL(day_weather_code,'99') AS weather_code       --白天天气
        ,day_air_temperature AS air_temperature --白天温度
        ,CASE WHEN day_wind_power LIKE '%12级%' THEN 1 
              WHEN day_wind_power LIKE '%11级%' THEN 2
              WHEN day_wind_power LIKE '%10级%' THEN 3
              WHEN day_wind_power LIKE '%9级%' THEN 4
              WHEN day_wind_power LIKE '%8级%' THEN 5
              WHEN day_wind_power LIKE '%7级%' THEN 6
              WHEN day_wind_power LIKE '%6级%' THEN 7
              WHEN day_wind_power LIKE '%5级%' THEN 8
              WHEN day_wind_power LIKE '%4级%' THEN 9
              WHEN day_wind_power LIKE '%3级%' THEN 10
              WHEN day_wind_power LIKE '%2级%' THEN 11
              WHEN day_wind_power LIKE '%1级%' THEN 12
            ELSE 99 END AS wind_power           --白天风力
        ,CASE WHEN day_wind_direction LIKE '%东北%' THEN 1 
              WHEN day_wind_direction LIKE '%东南%' THEN 2
              WHEN day_wind_direction LIKE '%东%' THEN 3
              WHEN day_wind_direction LIKE '%西北%' THEN 4
              WHEN day_wind_direction LIKE '%西南%' THEN 5
              WHEN day_wind_direction LIKE '%西%' THEN 6
              WHEN day_wind_direction LIKE '%北%' THEN 7
              WHEN day_wind_direction LIKE '%南%' THEN 8
            ELSE 9 END AS wind_direction    --白天风向 
        ,ds
        ,'day' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}'
    UNION ALL
    SELECT  
        store_code
        ,areacode 
        ,NVL(night_weather_code,'99') AS weather_code       --天气
        ,night_air_temperature AS air_temperature --温度
        ,CASE WHEN night_wind_power LIKE '%12级%' THEN 1 
              WHEN night_wind_power LIKE '%11级%' THEN 2
              WHEN night_wind_power LIKE '%10级%' THEN 3
              WHEN night_wind_power LIKE '%9级%' THEN 4
              WHEN night_wind_power LIKE '%8级%' THEN 5
              WHEN night_wind_power LIKE '%7级%' THEN 6
              WHEN night_wind_power LIKE '%6级%' THEN 7
              WHEN night_wind_power LIKE '%5级%' THEN 8
              WHEN night_wind_power LIKE '%4级%' THEN 9
              WHEN night_wind_power LIKE '%3级%' THEN 10
              WHEN night_wind_power LIKE '%2级%' THEN 11
              WHEN night_wind_power LIKE '%1级%' THEN 12
            ELSE 99 END AS wind_power           --白天风力
        ,CASE WHEN night_wind_direction LIKE '%东北%' THEN 1 
              WHEN night_wind_direction LIKE '%东南%' THEN 2
              WHEN night_wind_direction LIKE '%东%' THEN 3
              WHEN night_wind_direction LIKE '%西北%' THEN 4
              WHEN night_wind_direction LIKE '%西南%' THEN 5
              WHEN night_wind_direction LIKE '%西%' THEN 6
              WHEN night_wind_direction LIKE '%北%' THEN 7
              WHEN night_wind_direction LIKE '%南%' THEN 8
            ELSE 9 END AS wind_direction    --白天风向 
        ,ds
        ,'night' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}' 
    )
SELECT *
FROM weather
WHERE store_Code = '119571'


wind_power

SELECT wind_power,COUNT(1)
FROM alg_prd.dwd_forecast_table_basedata_lgbm_di_0806
WHERE ds > 0
  GROUP BY wind_power
  ;
SELECT wind_direction,COUNT(1)
FROM alg_prd.dwd_forecast_table_basedata_lgbm_di_0806
WHERE ds > 0
  GROUP BY wind_direction
  ;

SELECT *
FROM alg_prd_dev.dwd_forecast_table_model_di
WHERE ds = 20240721
  AND store_code = '119571'

SELECT *
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = 20240721
  AND store_code = '119571'
  AND source = 'lgbm'
;


SELECT *
FROM alg_prd_dev.dwd_forecast_table_model_di
WHERE ds = 20240715
  AND store_code = '119571'






------------------验证结果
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
AND ds = '20240721'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240721'
              AND ds = '20240720'
              --AND ds <= '20240629'  
              AND source = 'lgbm_0725'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;

------------------验证结果

WITH
weather AS  
    (
SELECT  
        store_code
        ,areacode 
        ,NVL(day_weather_code,'99') AS weather_code       --白天天气
        ,day_air_temperature AS air_temperature --白天温度
        ,CASE WHEN day_wind_power LIKE '%12级%' THEN 1 
              WHEN day_wind_power LIKE '%11级%' THEN 2
              WHEN day_wind_power LIKE '%10级%' THEN 3
              WHEN day_wind_power LIKE '%9级%' THEN 4
              WHEN day_wind_power LIKE '%8级%' THEN 5
              WHEN day_wind_power LIKE '%7级%' THEN 6
              WHEN day_wind_power LIKE '%6级%' THEN 7
              WHEN day_wind_power LIKE '%5级%' THEN 8
              WHEN day_wind_power LIKE '%4级%' THEN 9
              WHEN day_wind_power LIKE '%3级%' THEN 10
              WHEN day_wind_power LIKE '%2级%' THEN 11
              WHEN day_wind_power LIKE '%1级%' THEN 12
            ELSE 99 END AS wind_power           --白天风力
        ,CASE WHEN day_wind_direction LIKE '%东北%' THEN 1 
              WHEN day_wind_direction LIKE '%东南%' THEN 2
              WHEN day_wind_direction LIKE '%东%' THEN 3
              WHEN day_wind_direction LIKE '%西北%' THEN 4
              WHEN day_wind_direction LIKE '%西南%' THEN 5
              WHEN day_wind_direction LIKE '%西%' THEN 6
              WHEN day_wind_direction LIKE '%北%' THEN 7
              WHEN day_wind_direction LIKE '%南%' THEN 8
            ELSE 9 END AS wind_direction    --白天风向 
        ,ds
        ,'day' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds >= '20240702'
      AND ds <= '20240721'
      --AND store_code = '100728'
    UNION ALL
    SELECT  
        store_code
        ,areacode 
        ,NVL(night_weather_code,'99') AS weather_code       --天气
        ,night_air_temperature AS air_temperature --温度
        ,CASE WHEN night_wind_power LIKE '%12级%' THEN 1 
              WHEN night_wind_power LIKE '%11级%' THEN 2
              WHEN night_wind_power LIKE '%10级%' THEN 3
              WHEN night_wind_power LIKE '%9级%' THEN 4
              WHEN night_wind_power LIKE '%8级%' THEN 5
              WHEN night_wind_power LIKE '%7级%' THEN 6
              WHEN night_wind_power LIKE '%6级%' THEN 7
              WHEN night_wind_power LIKE '%5级%' THEN 8
              WHEN night_wind_power LIKE '%4级%' THEN 9
              WHEN night_wind_power LIKE '%3级%' THEN 10
              WHEN night_wind_power LIKE '%2级%' THEN 11
              WHEN night_wind_power LIKE '%1级%' THEN 12
            ELSE 99 END AS wind_power           --白天风力
        ,CASE WHEN night_wind_direction LIKE '%东北%' THEN 1 
              WHEN night_wind_direction LIKE '%东南%' THEN 2
              WHEN night_wind_direction LIKE '%东%' THEN 3
              WHEN night_wind_direction LIKE '%西北%' THEN 4
              WHEN night_wind_direction LIKE '%西南%' THEN 5
              WHEN night_wind_direction LIKE '%西%' THEN 6
              WHEN night_wind_direction LIKE '%北%' THEN 7
              WHEN night_wind_direction LIKE '%南%' THEN 8
            ELSE 9 END AS wind_direction    --白天风向 
        ,ds
        ,'night' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds >= '20240702'
      AND ds <= '20240721'
      --AND store_code = '100728'
    )
select  --a.time_region,weather_code,
    AVG(a.forecast_qty) AS "预测销量"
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
(SELECT store_code,time_region,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'lgbm'
AND ds >= '20240702'
AND ds <= '20240721'
      --AND store_code = '100728'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time,time_region
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code,time_region,forecast_date
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = ds + 1
              AND ds >= '20240701'
              AND ds <= '20240721'
              --AND ds <= '20240629'  
              AND source = 'lgbm_0725'
      --AND store_code = '100728'
            GROUP BY store_code,time_region,forecast_date
              ) b ON a.store_code = b.store_code
                 AND a.time_region = b.time_region
                 AND a.adb_time = b.forecast_date
    JOIN weather AS c
      ON a.store_code = c.store_code
     AND a.time_region = c.time_region
     AND a.adb_time = c.ds
--group by a.time_region,weather_code
;


SELECT *
FROM weather
WHERE store_Code = '119571'



