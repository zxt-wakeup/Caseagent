--@exclude_input=alg_prd.ods_store_poi_features_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-10-18 13:39:13
--创建者:刘杰 
--所属主题：(例如：算法域)
--功能说明：桌数预测pai任务数据预处理
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=forecast_table_features.py;

WITH wd AS
    (SELECT  a.ds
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
            WHERE a.ds <= replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), 3, 'dd'),1,10),'-','')
        ) a
        WHERE decline_offset = 4
    )
,basedate AS 
    (SELECT 
        a.store_code,b.area_city_id,area_level,b.pro_id,mj,a.time_region,
        c.day_of_week,a.busi_date AS ds, 
        cast(nvl(a.real_qty,0) as string) as qty
    FROM    
        (SELECT distinct
            a.store_code,a.time_region,a.busi_date,real_qty
        FROM alg_prd.ods_forecast_sale_table_basedata_fix_di a
        JOIN wd 
          ON a.store_code = wd.store_code
         AND a.ds >= replace(substr(dateadd(to_date(wd.ds, 'yyyymmdd'), -25, 'dd'),1,10),'-','')
         AND a.ds <= replace(substr(dateadd(to_date(wd.ds, 'yyyymmdd'), 5, 'dd'),1,10),'-','')
         AND a.ds <= '${bizdate}'
        WHERE cycle = '1'  
        AND a.real_qty >= 5
        ) a 
    INNER JOIN 
        (SELECT 
            store_code,area_city_id
            ,CASE WHEN area_level = '一线城市' THEN '1'
                WHEN area_level = '新一线城市' THEN '2'
                WHEN area_level = '二线城市' THEN '3'
                WHEN area_level = '三线城市' THEN '4'
                WHEN area_level = '四线城市' THEN '5'
                WHEN area_level = '五线城市' THEN '6'
            ELSE 0 END AS area_level,pro_id
            ,IF(mj_store_id IS NOT NULL,1,0) AS mj 
        FROM 
            cmdm.dim_pub_store_basic
        WHERE ds = '${yestdate}' 
        AND store_type = '大陆'
        ) b
    ON a.store_code = b.store_code
    INNER JOIN 
        cmdm.dim_date_ya c 
    ON a.busi_date = TO_CHAR(c.date_time,'yyyymmdd')
    )
,weather AS  
    (SELECT  
        a.store_code,a.areacode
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
    UNION ALL
    SELECT  
        a.store_code,a.areacode
        ,CASE 
            WHEN a.night_weather = '雾'     THEN '18'
            WHEN a.night_weather = '大雨'   THEN '09'
            WHEN a.night_weather = '中雨'   THEN '08'
            WHEN a.night_weather = '大暴雨' THEN '11'
            WHEN a.night_weather = '阵雨'   THEN '03'
            WHEN a.night_weather = '多云'   THEN '01'
            WHEN a.night_weather = '晴'     THEN '00'
            WHEN a.night_weather = '小雨'   THEN '07'
            WHEN a.night_weather = '阴'     THEN '02'
            WHEN a.night_weather = '暴雨'   THEN '10'
            WHEN a.night_weather = '雷阵雨' THEN '04'
        ELSE a.night_weather_code END AS weather_code
        ,a.night_air_temperature AS air_temperature 
        ,a.ds
        ,'night' AS time_region
        --,IF(a.night_air_temperature - b.night_air_temperature > 0,a.night_air_temperature - b.night_air_temperature,0) AS rise_offset
        --,ABS(IF(a.night_air_temperature - b.night_air_temperature < 0,a.night_air_temperature - b.night_air_temperature,0)) AS decline_offset
        ,CASE WHEN a.night_air_temperature - b.night_air_temperature > 0 AND a.night_air_temperature - b.night_air_temperature <= 5 THEN 1
              WHEN a.night_air_temperature - b.night_air_temperature > 5 AND a.night_air_temperature - b.night_air_temperature <= 10 THEN 2
              WHEN a.night_air_temperature - b.night_air_temperature > 10 AND a.night_air_temperature - b.night_air_temperature <= 15 THEN 3
              WHEN a.night_air_temperature - b.night_air_temperature > 15 THEN 4
        ELSE 0 END AS rise_offset
        ,CASE WHEN a.night_air_temperature - b.night_air_temperature < 0 AND a.night_air_temperature - b.night_air_temperature >= -5 THEN 1
              WHEN a.night_air_temperature - b.night_air_temperature < -5 AND a.night_air_temperature - b.night_air_temperature >= -10 THEN 2
              WHEN a.night_air_temperature - b.night_air_temperature < -10 AND a.night_air_temperature - b.night_air_temperature >= -15 THEN 3
              WHEN a.night_air_temperature - b.night_air_temperature < -15 THEN 4
        ELSE 0 END AS decline_offset
    FROM alg_prd.ods_future_weather_week_di AS a
    LEFT JOIN alg_prd.ods_future_weather_week_di AS b
         ON a.store_code = b.store_code
        AND b.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
    WHERE a.ds <= '${bizdate}' 
    ) 
,poi AS 
    (SELECT 
        store_code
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
    )
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_table_basedata_lgbm_di_test PARTITION (ds='${bizdate}')
SELECT TRANSFORM(a.*) USING 'python forecast_table_features.py' 
    AS 
    (store_code,city,city_level,province,mj,time_region,wk,ds,weather_code,air_temperature,num_residence,num_school,num_shopping,num_catering,num_sights,qty,cycle_ratio,rise_ratio,decline_ratio,rise_offset,decline_offset,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum2,sum3,sum7,sum9,sum10,sum14,trend1,trend2,trend3,trend7,period)
FROM 
    (SELECT 
        a.store_code,a.area_city_id,a.area_level,a.pro_id,a.mj,a.time_region,a.day_of_week,
        a.ds,b.weather_code,b.air_temperature,c.num_residence,c.num_school,c.num_shopping,   
        c.num_catering,c.num_sights,a.qty
        ,'0' AS cycle_ratio    --全城桌数同比
        ,'0' AS rise_ratio     --全城门店上升比例
        ,'0' AS decline_ratio  --全城门店下降比例
        ,b.rise_offset    --上升偏差
        ,b.decline_offset --下降偏差
    FROM 
        basedate a 
    LEFT JOIN 
        weather b 
    ON a.store_code = b.store_code 
    AND a.ds = b.ds 
    AND a.time_region = b.time_region 
    LEFT JOIN 
        poi c 
    ON a.store_code = c.store_code
    --WHERE a.store_code = '108189'
    DISTRIBUTE BY a.store_code SORT BY a.store_code,a.time_region,a.ds
  ) a
;
