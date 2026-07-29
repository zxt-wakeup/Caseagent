
--- 关联特征表
-- 真实销量
-- DROP TABLE IF EXISTS hzy_predict_future_sales0731;
-- create table hzy_predict_future_sales0731 as 
WITH tb AS 
(
    SELECT  a.store_code
            ,a.area_city_id
            ,CASE   WHEN a.area_level = '一线城市' THEN 'a'
                    WHEN a.area_level = '新一线城市' THEN 'b'
                    WHEN a.area_level = '二线城市' THEN 'c'
                    WHEN a.area_level = '三线城市' THEN 'd'
                    WHEN a.area_level = '四线城市' THEN 'e'
                    WHEN a.area_level = '五线城市' THEN 'f'
                    ELSE 0
            END AS area_level
            ,a.pro_id
            ,a.mj
            ,a.dish_type_children_code
            ,a.day_of_week
            ,a.adb_time AS ds
            ,w.day_weather_code --白天天气编码
            ,w.day_air_temperature --白天温度
            ,w.night_weather_code --夜晚天气编码
            ,w.night_air_temperature --夜晚温度
            ,p.num_residence --住宅
            ,p.num_school --学校
            ,p.num_shopping --购物
            ,p.num_catering --餐饮
            ,p.num_sights --风景名胜
            ,CAST(NVL(a.qty,0) AS STRING) AS qty
    FROM    alg_prd.dwd_forecast_dish_classify_reg_fix_di a
    LEFT JOIN   (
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
                    WHERE   ds <= '${bizdate}'
                    AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                ) w
    ON      a.store_code = w.store_code
    AND     a.ds = w.ds
    LEFT JOIN   (
                    SELECT  store_code
                            ,NVL(num_residence,0) AS num_residence --住宅
                            ,IF(NVL(num_school,0) >= 1,1,0) AS num_school --学校
                            ,IF(NVL(num_shopping,0) >= 1,1,0) AS num_shopping --购物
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
                            END AS num_catering --餐饮
                            ,CASE   WHEN NVL(num_sights,0) = 0 THEN 0
                                    WHEN NVL(num_sights,0) = 1 THEN 1
                                    WHEN NVL(num_sights,0) = 2 THEN 2
                                    WHEN NVL(num_sights,0) = 3 THEN 3
                                    WHEN NVL(num_sights,0) = 4 THEN 4
                                    WHEN NVL(num_sights,0) >= 5 THEN 5
                                    ELSE 0
                            END AS num_sights --风景名胜
                    FROM    alg_prd.ods_store_poi_features_df
                    WHERE   ds = '20220919'
                ) p
    ON      a.store_code = p.store_code
    WHERE   (
                (
                            a.ds <= '${bizdate}'
                            AND     a.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                )
    )
)
,linshi1 AS 
(
    -- 真实销量表
    SELECT  a.store_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.ds
            ,a.dish_code
            ,SUM(NVL(b.pay_quantity,0) + NVL(b.free_quantity,0) + NVL(b.gift_quantity,0)) AS sale_quantity
    FROM    (
                SELECT  store_code
                        ,dish_unicode
                        ,mdm_dish_id
                        ,ds
                        ,dish_name
                        ,dish_code
                FROM    cmdm.dim_itm_dish
                WHERE   dish_type IN ('1','2')
                AND     is_delete = 'N'
                AND     is_sale = 'Y'
                AND     ds <= '${bizdate}'
                AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) a
    LEFT JOIN   (
                    SELECT  dish_connect_stan_id
                            ,CAST(SUM(pay_quantity) AS BIGINT) pay_quantity
                            ,CAST(SUM(free_quantity) AS BIGINT) free_quantity
                            ,CAST(SUM(gift_quantity) AS BIGINT) gift_quantity
                            ,ds
                    FROM    edw_prd.dws_trd_dish_sale_shop_di -- 真实销量表
                    WHERE   ds <= '${bizdate}'
                    AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                    GROUP BY dish_connect_stan_id
                             ,ds
                ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code
             ,a.dish_unicode
             ,a.dish_name
             ,a.dish_code
             ,a.ds
),
 tb1 AS (
                SELECT  *
                FROM    alg_prd.dwd_urgent_history_df b
                WHERE     b.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
           )
    
--- linshi2 
,table2 AS 
(
   SELECT  a.*
            ,IF(b.dish_unicode IS NOT NULL,1,0) AS act_label
    FROM    linshi1 a
    LEFT JOIN tb1 b
           ON   a.store_code = b.store_code
                AND     a.dish_unicode = b.dish_unicode
                AND     a.ds = b.ds
)

,linshi11 AS 
(
    SELECT  *
            ,1 AS empty_label
    FROM    table2 a
    WHERE   
EXISTS(
                SELECT  1
                FROM    uds.ads_itm_sell_out_increase_di b
                WHERE   a.store_code = b.store_code
                AND     a.dish_code = b.dish_code
                AND     a.ds >= DATE_FORMAT(CAST(b.create_time AS TIMESTAMP),'yyyyMMdd')
                AND     a.ds <= DATE_FORMAT(CAST(b.cancle_time AS TIMESTAMP),'yyyyMMdd')
                AND     b.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) 
    UNION ALL
    SELECT  *
            ,0 AS empty_label
    FROM    table2 a
    WHERE   NOT 
EXISTS(
                SELECT  1
                FROM    uds.ads_itm_sell_out_increase_di b
                WHERE   a.store_code = b.store_code
                AND     a.dish_code = b.dish_code
                AND     a.ds >= DATE_FORMAT(CAST(b.create_time AS TIMESTAMP),'yyyyMMdd')
                AND     a.ds <= DATE_FORMAT(CAST(b.cancle_time AS TIMESTAMP),'yyyyMMdd')
                AND     b.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) 
)
,linshi2 AS 
(
    SELECT  *
    FROM    tb
)
,linshi3 AS 
(
    -- 关联dish_unicode
    SELECT  a.*
            ,b.dish_unicode
    FROM    linshi2 a
    INNER JOIN  (
                    SELECT  *
                    FROM    (
                                SELECT  DISTINCT dish_unicode
                                        ,dish_type_children_code
                                        ,store_code
                                FROM    cmdm.dim_itm_dish
                                WHERE   dish_type IN ('1','2')
                                AND     is_delete = 'N'
                                AND     is_sale = 'Y'
                                AND     ds = MAX_PT("cmdm.dim_itm_dish")
                            )  -- 用最新的即可
                ) b
    ON      a.dish_type_children_code = b.dish_type_children_code
    AND     a.store_code = b.store_code
)
,linshi4 AS 
(
    -- 关联真实销量
    SELECT  a.*
            ,b.sale_quantity,b.act_label,b.empty_label
    FROM    linshi3 a
    LEFT JOIN linshi11 b
    ON      a.store_code = b.store_code
    AND     a.dish_unicode = b.dish_unicode
    AND     a.ds = b.ds
),
linshi5 as ( -- 桌数信息
    SELECT store_code,ds,time_region,sum(real_qty) as real_qty from alg_prd.ods_forecast_sale_table_basedata_di where ds>20230101 GROUP BY store_code,ds,time_region
),
linshi6 as ( -- 加桌数
    SELECT a.*,b.real_qty as day_table_qty,c.real_qty as night_table_qty from linshi4 a left JOIN linshi5 b on a.store_code = b.store_code and a.ds=b.ds and b.time_region='day' 
    LEFT JOIN  linshi5 c on a.store_code = c.store_code and a.ds=c.ds and c.time_region='night' 
),
linshi7 as ( -- 修正后的销量
    SELECT a.* ,b.sale_quantity as revise_quantity from linshi6 a left JOIN (SELECT DISTINCT store_code,dish_unicode,ds,sale_quantity from alg_prd.ods_forecast_dish_sale_statistics_fix_di where ds>20230801) b 
    on a.store_code=b.store_code and a.dish_unicode=b.dish_unicode and a.ds=b.ds
)
SELECT  count(1) FROM    linshi7 ;



SELECT COUNT(1) from hzy_predict_future_sales0731;
-- 1911577
SELECT  COUNT(1)
FROM    (
            SELECT  DISTINCT dish_unicode
                    ,dish_type_children_code
            FROM    cmdm.dim_itm_dish
            WHERE   dish_type IN ('1','2')
            AND     is_delete = 'N'
            AND     is_sale = 'Y'
            AND     ds = MAX_PT("cmdm.dim_itm_dish")
        ) 
;

SELECT  *
FROM    (
            SELECT  store_code
                    ,dish_unicode
                    ,COUNT(1) AS num
            FROM    cmdm.dim_itm_dish a
            WHERE   dish_type IN ('1','2')
            AND     is_delete = 'N'
            AND     is_sale = 'Y'
            AND     ds = MAX_PT("cmdm.dim_itm_dish")
            AND     
EXISTS(
                        SELECT  1
                        FROM    cmdm.dim_pub_store_basic b
                        WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                    ) 
            GROUP BY store_code
                     ,dish_unicode
        ) 
WHERE   num > 1
;

SELECT  *
FROM    cmdm.dim_pub_store_basic
WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
;

SELECT  DISTINCT adb_time
FROM    alg_prd.dwd_forecast_dish_calssify_features_di
WHERE   ds = MAX_PT("alg_prd.dwd_forecast_dish_calssify_features_di")
;

SELECT  DISTINCT adb_time
FROM    alg_prd.dwd_forecast_dish_classify_reg_fix_di a
WHERE   ds = MAX_PT("alg_prd.dwd_forecast_dish_classify_reg_fix_di")
;

SELECT  REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
;

WITH linshi1 AS 
(
    -- 真实销量表 3kw
    SELECT  a.store_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.ds
            ,a.dish_code
            ,SUM(NVL(b.pay_quantity,0) + NVL(b.free_quantity,0) + NVL(b.gift_quantity,0)) AS sale_quantity
    FROM    (
                SELECT  store_code
                        ,dish_unicode
                        ,mdm_dish_id
                        ,ds
                        ,dish_name
                        ,dish_code
                FROM    cmdm.dim_itm_dish
                WHERE   dish_type IN ('1','2')
                AND     is_delete = 'N'
                AND     is_sale = 'Y'
                AND     ds <= '${bizdate}'
                AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) a
    LEFT JOIN   (
                    SELECT  dish_connect_stan_id
                            ,CAST(SUM(pay_quantity) AS BIGINT) pay_quantity
                            ,CAST(SUM(free_quantity) AS BIGINT) free_quantity
                            ,CAST(SUM(gift_quantity) AS BIGINT) gift_quantity
                            ,ds
                    FROM    edw_prd.dws_trd_dish_sale_shop_di -- 真实销量表
                    WHERE   ds <= '${bizdate}'
                    AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                    GROUP BY dish_connect_stan_id
                             ,ds
                ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code
             ,a.dish_unicode
             ,a.dish_name
             ,a.dish_code
             ,a.ds
)
SELECT  COUNT(1)
FROM    hzy_predict_future_sales0725
;

---- 123 
WITH linshi1 AS 
(
    -- 真实销量表
    SELECT  a.store_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.ds
            ,a.dish_code
            ,SUM(NVL(b.pay_quantity,0) + NVL(b.free_quantity,0) + NVL(b.gift_quantity,0)) AS sale_quantity
    FROM    (
                SELECT  store_code
                        ,dish_unicode
                        ,mdm_dish_id
                        ,ds
                        ,dish_name
                        ,dish_code
                FROM    cmdm.dim_itm_dish
                WHERE   dish_type IN ('1','2')
                AND     is_delete = 'N'
                AND     is_sale = 'Y'
                AND     ds <= '${bizdate}'
                AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) a
    LEFT JOIN   (
                    SELECT  dish_connect_stan_id
                            ,CAST(SUM(pay_quantity) AS BIGINT) pay_quantity
                            ,CAST(SUM(free_quantity) AS BIGINT) free_quantity
                            ,CAST(SUM(gift_quantity) AS BIGINT) gift_quantity
                            ,ds
                    FROM    edw_prd.dws_trd_dish_sale_shop_di -- 真实销量表
                    WHERE   ds <= '${bizdate}'
                    AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                    GROUP BY dish_connect_stan_id
                             ,ds
                ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code
             ,a.dish_unicode
             ,a.dish_name
             ,a.dish_code
             ,a.ds
)
SELECT  *
FROM    linshi1
;

SELECT  *
FROM    hzy_predict_future_sales0725
;

SELECT  DISTINCT area_city_name
        ,area_city_id
FROM    cmdm.dim_pub_store_basic
WHERE   ds > 20240101
AND     store_code = 100704
;

WITH linshi1 AS 
(
    -- 真实销量表
    SELECT  a.store_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.ds
            ,a.dish_code
            ,SUM(NVL(b.pay_quantity,0) + NVL(b.free_quantity,0) + NVL(b.gift_quantity,0)) AS sale_quantity
    FROM    (
                SELECT  store_code
                        ,dish_unicode
                        ,mdm_dish_id
                        ,ds
                        ,dish_name
                        ,dish_code
                FROM    cmdm.dim_itm_dish
                WHERE   dish_type IN ('1','2')
                AND     is_delete = 'N'
                AND     is_sale = 'Y'
                AND     ds <= '${bizdate}'
                AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
            ) a
    LEFT JOIN   (
                    SELECT  dish_connect_stan_id
                            ,CAST(SUM(pay_quantity) AS BIGINT) pay_quantity
                            ,CAST(SUM(free_quantity) AS BIGINT) free_quantity
                            ,CAST(SUM(gift_quantity) AS BIGINT) gift_quantity
                            ,ds
                    FROM    edw_prd.dws_trd_dish_sale_shop_di -- 真实销量表
                    WHERE   ds <= '${bizdate}'
                    AND     ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),CAST('${duration}' AS INT),'dd'),1,10),'-','')
                    GROUP BY dish_connect_stan_id
                             ,ds
                ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code
             ,a.dish_unicode
             ,a.dish_name
             ,a.dish_code
             ,a.ds
)
SELECT  dish_name
        ,SUM(sale_quantity)
FROM    linshi1
GROUP BY dish_name
;


--- 
select DISTINCT act_label FROM hzy_predict_future_sales0731;