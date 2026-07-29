SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE ds = 20230205
AND source='lgbm'



SELECT 
    store_code,
    area_city_id,
    pro_id,
    day_of_week,
    dish_unicode as dish,
    dish_type_children_code,
    sale_quantity,
    ds
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds >= 20230105
and ds <= 20230205
and area_city_id not in ('820000','710000','810000')
AND store_code='107515'
and dish_type_children_code = '0901'
AND dish_unicode = '30009'
;


SELECT 
    store_code,
    area_city_id,
    pro_id,
    day_of_week,
    dish_unicode as dish,
    dish_type_children_code,
    sale_quantity,
    ds
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds >= 20221224
and ds <= 20230206
and area_city_id not in ('820000','710000','810000')
AND store_code='107515'
and dish_type_children_code = '0901'
order by store_code,ds,dish


SELECT *
FROM alg_prd_dev.dwd_forecast_dish_sale_ratio_model_di 
WHERE ds = 20230206
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
WHERE ds = 20230206
AND source='lgbm'
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
WHERE ds = 20230206
AND source='lgbm'
;



SELECT *
 FROM alg_prd.dwd_forecast_dish_sale_model_di
WHERE ds = '${bizdate}'
 AND source = 'lgbm'
 AND store_code = '100716'
 AND dish_unicode = '1001202'
;

SELECT *
    FROM  alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '${bizdate}'
 AND store_code = '100644'
 AND dish_unicode = '51036'
 ;

 SELECT 
    m.store_code
    ,m.dish_unicode
    ,m.forecast_date
    ,if(m.forecast_qty=0,s.sale_quantity,m.forecast_qty) AS forecast_qty
    ,concat(m.calc_log,',statistics：',NVL(s.sale_quantity,0)) AS calc_log
    ,m.version
    ,m.source
    ,m.calc_log
    ,s.sale_quantity
FROM (
    SELECT 
        store_code
        ,dish_unicode
        ,forecast_date
        ,forecast_qty
        ,calc_log
        ,version
        ,source
    FROM 
        (SELECT 
            b1.store_code,b1.dish_unicode,b1.forecast_date,b1.forecast_qty,b1.source,b1.calc_log,b1.version,b2.source as source2
            ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.dish_unicode,b1.forecast_date ORDER BY b2.priority) AS rn  
        FROM 
            (SELECT store_code,dish_unicode,forecast_date,forecast_qty,source,calc_log,version
            FROM alg_prd.dwd_forecast_dish_sale_model_di
            WHERE ds = '${bizdate}'
            AND source IN ('lgbm','pocket')
            ) b1
        LEFT JOIN (
            SELECT priority,source FROM alg_prd.ods_forecast_model_priority WHERE type = 'forecast_dish'
            ) b2
        ON  b1.source = b2.source
        ) a
    WHERE a.rn = 1
    ) m 
LEFT JOIN (
    SELECT 
        store_code
        ,dish_unicode
        ,forecast_date
        ,sale_quantity
    FROM alg_prd.dwd_forecast_dish_sale_statistics_di 
    WHERE ds='${bizdate}'
    ) s 
ON m.store_code = s.store_code
AND m.dish_unicode = s.dish_unicode
AND m.forecast_date = s.forecast_date
WHERE m.store_code = '100716'
 AND m.dish_unicode = '1001202'
;