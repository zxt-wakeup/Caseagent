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

WITH fix AS
    (SELECT   
        store_code,adb_time,real_qty
        ,row_number() OVER (PARTITION BY t2,store_code ORDER BY adb_time ASC) AS ab_day 
    FROM 
        (SELECT 
            a.date_day AS adb_time
            ,ds,a.store_code
            ,NVL(b.real_qty,0) AS real_qty
            ,rank() over(partition by a.store_code order by a.date_day)
            ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
            ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
        FROM 
            (SELECT 
                REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
            FROM 
                cmdm.dim_date_ya a 
            left join 
                cmdm.dim_pub_store_basic b 
            ON  REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
            AND b.ds <= '${bizdate}'
            AND b.ds >= '${yestdate}'
            WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
            AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${yestdate}'
            ) a
        LEFT JOIN 
            (SELECT 
                ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
            FROM alg_prd.ods_forecast_sale_table_basedata_di b 
            WHERE b.ds <= '${bizdate}'
            AND b.ds >= '${yestdate}'
            group by ds,store_code) b
        ON a.date_day = b.ds 
        AND a.store_code = b.store_code
        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
        )
    )
,basedate AS 
    (SELECT 
        a.store_code,b.area_city_id,area_level,b.pro_id,mj ,a.time_region,
        c.day_of_week,a.busi_date AS ds, 
        cast(nvl(a.real_qty,0) as string) as qty
    FROM    
        (SELECT 
            store_code,time_region,busi_date,real_qty
        FROM 
            alg_prd.ods_forecast_sale_table_basedata_fix_di a                         
        WHERE ds >= '${start}' AND ds <= '${bizdate}' AND cycle = '1'  
        --连续两天桌数为0 去掉
        AND NOT EXISTS ( SELECT 1 FROM fix WHERE fix.ab_day >= 2 AND a.store_code = fix.store_code)
        ) a 
    INNER JOIN 
        (SELECT 
            store_code
            ,area_city_id
            ,CASE WHEN area_level = '一线城市' THEN 'a'
                WHEN area_level = '新一线城市' THEN 'b'
                WHEN area_level = '二线城市' THEN 'c'
                WHEN area_level = '三线城市' THEN 'd'
                WHEN area_level = '四线城市' THEN 'e'
                WHEN area_level = '五线城市' THEN 'f'
                WHEN country_name IN ('中国台湾','中国香港','中国澳门') THEN 'a'
            ELSE 0 END AS area_level
            ,pro_id
            ,IF(mj_store_id IS NOT NULL,1,0) AS mj 
        FROM 
            cmdm.dim_pub_store_basic
        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
        AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
        ) b
    ON a.store_code = b.store_code
    INNER JOIN 
        cmdm.dim_date_ya c 
    ON a.busi_date = TO_CHAR(c.date_time,'yyyymmdd')
    )
,la_we AS --同城桌数占比
    (SELECT a.ds,a.time_region,a.area_city_id
    ,SUM(CASE WHEN NVL(a.qty,0) > NVL(b.qty,0) THEN 1 ELSE 0 END) zxsl
    ,SUM(CASE WHEN NVL(a.qty,0) > NVL(b.qty,0) THEN 1 ELSE 0 END)/COUNT(1) AS zxzb
    ,SUM(CASE WHEN NVL(a.qty,0) < NVL(b.qty,0) THEN 1 ELSE 0 END)/COUNT(1) AS fxzb
    ,SUM(CASE WHEN NVL(a.qty,0) < NVL(b.qty,0) THEN 1 ELSE 0 END) fxsl
    ,SUM(a.qty)/SUM(b.qty) AS zb
    FROM (SELECT 
            a.store_code,b.area_city_id,a.time_region,
            a.busi_date AS ds, 
            SUM(a.real_qty) as qty
        FROM    
            (SELECT 
                store_code,time_region,busi_date,real_qty
            FROM 
                alg_prd.ods_forecast_sale_table_basedata_fix_di a                         
            WHERE ds >= '${start}' AND ds <= '${bizdate}' AND cycle = '1'
            --AND a.store_code = '100644'
            ) a 
        INNER JOIN 
            (SELECT 
                store_code
                ,area_city_id
            FROM 
                cmdm.dim_pub_store_basic
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
            ) b
        ON a.store_code = b.store_code
        GROUP BY a.store_code,b.area_city_id,a.time_region,a.busi_date) a
        JOIN (SELECT 
                    b.store_code,b.area_city_id,a.time_region,
                    a.busi_date AS ds, 
                    SUM(a.real_qty) as qty
                FROM    
                    (SELECT 
                        store_code,time_region,busi_date,real_qty
                    FROM 
                        alg_prd.ods_forecast_sale_table_basedata_fix_di a                         
                    WHERE ds >= '${start_7}' AND ds <= '${bizdate}' AND cycle = '1'
                    --AND a.store_code = '100644'
                    ) a 
                INNER JOIN 
                    (SELECT 
                        store_code
                        ,area_city_id
                    FROM 
                        cmdm.dim_pub_store_basic
                    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    ) b
                ON a.store_code = b.store_code
                GROUP BY b.store_code,b.area_city_id,a.time_region,a.busi_date) b
        ON a.area_city_id = b.area_city_id
        AND a.store_code = b.store_code
        AND a.time_region = b.time_region
        AND a.ds = replace(substr(dateadd(to_date(b.ds, 'yyyymmdd'), 7, 'dd'),1,10),'-','')
    GROUP BY a.ds,a.time_region,a.area_city_id
    )
,weather AS  
    (SELECT  
        store_code,areacode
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
        ELSE day_weather_code END AS weather_code
        ,day_air_temperature AS air_temperature,ds,'day' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}'
    UNION ALL
    SELECT  
        store_code,areacode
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
        ELSE night_weather_code END AS weather_code
        ,night_air_temperature AS air_temperature 
        ,ds,'night' AS time_region
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}' 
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
    WHERE ds = '20240710'
    )
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_table_basedata_lgbm_di PARTITION (ds='${bizdate}')
SELECT TRANSFORM(a.*) USING 'python forecast_table_features.py' 
    AS 
    (store_code,city,city_level,province,mj,time_region,wk,ds,weather_code,air_temperature,num_residence,num_school,num_shopping,num_catering,num_sights,qty,cycle_ratio,rise_ratio,decline_ratio,sample_weight,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum2,sum3,sum7,sum9,sum10,sum14,trend1,trend2,trend3,trend7,period)
FROM 
    (SELECT 
        a.store_code,a.area_city_id,a.area_level,a.pro_id
        ,CASE WHEN a.ds >= 20230610 AND a.ds < 20230901 THEN 1
             WHEN a.ds >= 20240610 AND a.ds < 20240901 THEN 1
            ELSE 0 END AS mj
        ,a.time_region,a.day_of_week,
        a.ds,b.weather_code,b.air_temperature,c.num_residence,c.num_school,c.num_shopping,   
        c.num_catering,c.num_sights,a.qty
        ,d.zb AS cycle_ratio    --全城桌数同比
        ,d.zxzb AS rise_ratio     --全城门店上升比例
        ,d.fxzb AS decline_ratio  --全城门店下降比例
        ,CASE WHEN a.ds = '${bizdate}' THEN 3
             WHEN a.ds = replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'dd'),1,10),'-','') 
               OR a.ds = replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -2, 'dd'),1,10),'-','') 
             THEN 2
        ELSE 1 END AS sample_weight  --样本权重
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
    LEFT JOIN 
        la_we d 
    ON a.ds = replace(substr(dateadd(to_date(d.ds, 'yyyymmdd'), 1, 'dd'),1,10),'-','')
    AND a.time_region = d.time_region 
    AND a.area_city_id = d.area_city_id
    --WHERE a.store_code = '100716'
    DISTRIBUTE BY a.store_code SORT BY a.store_code,a.time_region,a.ds
  ) a
;

