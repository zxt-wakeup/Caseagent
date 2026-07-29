--odps sql 
--********************************************************************--
--创建时间:2023-01-10 16:46:51
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') 
    )
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_statistics_di PARTITION (ds=${bizdate})
SELECT 
    t1.store_code,
    t1.dish_unicode,
    t1.forecast_date,
    t1.day_of_week,
    CASE 
        WHEN nvl(t2.sale_quantity,0) != 0 THEN t2.sale_quantity
        WHEN nvl(t3.sale_quantity,0) != 0 THEN t3.sale_quantity
        WHEN nvl(t4.sale_quantity,0) != 0 THEN t4.sale_quantity
        WHEN nvl(t5.sale_quantity,0) != 0 THEN t5.sale_quantity
        WHEN nvl(t6.sale_quantity,0) != 0 THEN t6.sale_quantity
        ELSE 0
    END AS sale_quantity,
    -- IF (nvl(t2.sale_quantity,0) != 0, t2.sale_quantity, nvl(t3.sale_quantity,0)) AS sale_quantity,
    GETDATE()
FROM (
    SELECT 
        /* + mapjoin(b) */
        store_code,
        dish_unicode,
        c.day_of_week,
        sale_quantity,
        b.forecast_date,
        area_city_id,
        ds
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di a 
    LEFT JOIN t_date b
    LEFT JOIN cmdm.dim_date_ya c
    ON b.forecast_date = to_char(c.date_time,'yyyymmdd')
    WHERE ds=${bizdate}
    -- AND store_code='107515'
    ) t1
-- 上周门店菜品销量作为预测
LEFT JOIN (
    SELECT 
        store_code,
        dish_unicode,
        day_of_week,
        sale_quantity,
        ds
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-6,'dd'),'yyyymmdd')
    AND ds <= ${bizdate}
    -- AND store_code='107515'
    ) t2
ON t1.store_code = t2.store_code
AND t1.dish_unicode = t2.dish_unicode
AND t1.day_of_week = t2.day_of_week
-- 上上周门店菜品销量作为预测
LEFT JOIN (
    SELECT 
        store_code,
        dish_unicode,
        day_of_week,
        sale_quantity,
        ds
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds <= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-7,'dd'),'yyyymmdd')
    -- AND store_code='107515'
    ) t3
ON t1.store_code = t3.store_code
AND t1.dish_unicode = t3.dish_unicode
AND t1.day_of_week = t3.day_of_week
-- 上周全周门店菜品平均销量作为预测
LEFT JOIN (
    SELECT 
        store_code,
        dish_unicode,
        avg(nvl(sale_quantity,0)) AS sale_quantity
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-6,'dd'),'yyyymmdd')
    AND ds <= ${bizdate}
    GROUP BY 
        store_code,
        dish_unicode
    ) t4 
ON t1.store_code = t4.store_code
AND t1.dish_unicode = t4.dish_unicode
-- 上周同城市菜品平均销量作为预测
LEFT JOIN (
    SELECT 
        area_city_id,
        dish_unicode,
        day_of_week,
        avg(sale_quantity) as sale_quantity
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-6,'dd'),'yyyymmdd')
    AND ds <= ${bizdate}
    GROUP BY 
        area_city_id,
        dish_unicode,
        day_of_week
    ) t5
ON t1.area_city_id = t5.area_city_id
AND t1.dish_unicode = t5.dish_unicode
AND t1.day_of_week = t5.day_of_week
-- 上上周同城市菜品平均销量作为预测
LEFT JOIN (
    SELECT 
        area_city_id,
        dish_unicode,
        day_of_week,
        avg(sale_quantity) as sale_quantity
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds <= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-7,'dd'),'yyyymmdd')
    GROUP BY 
        area_city_id,
        dish_unicode,
        day_of_week
    ) t6
ON t1.area_city_id = t6.area_city_id
AND t1.dish_unicode = t6.dish_unicode
AND t1.day_of_week = t6.day_of_week
-- -- 上周全周同城
-- LEFT JOIN (
--     SELECT 
--         area_city_id,
--         dish_unicode,
--         CEIL(avg(nvl(sale_quantity,0))) AS sale_quantity
--     FROM (
--         SELECT store_code,dish_unicode,area_city_id,sum(nvl(sale_quantity,0)) AS sale_quantity
--         FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
--         WHERE ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-6,'dd'),'yyyymmdd')
--         AND ds <= ${bizdate}
--         GROUP BY store_code,dish_unicode,area_city_id
--         HAVING sale_quantity > 0
--         )
--     GROUP BY 
--         area_city_id,
--         dish_unicode
--     ) t7
-- ON t1.area_city_id = t7.area_city_id
-- AND t1.dish_unicode = t7.dish_unicode
;