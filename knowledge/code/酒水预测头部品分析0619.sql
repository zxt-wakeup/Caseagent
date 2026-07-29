
SELECT dish_type_children_name,dish_code,dish_name,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds = 20240618
  AND model = 'final'
  AND dish_type_children_name IN ('酒类','瓶装饮料','酒水')
GROUP BY dish_type_children_name,dish_code,dish_name
;

SELECT *
FROM alg_prd.dwd_itm_dish_level_abc_wi
WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_wi')
  AND dish_type_children_name IN ('其他酒类','啤酒','白酒','红酒','饮料')
  AND is_abc = 'A' 
;

SELECT *
FROM alg_prd.dwd_itm_dish_level_abc_wi
WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_wi')
  AND dish_type_children_name IN ('其他酒类','啤酒','白酒','红酒','饮料')
  AND store_code = '100656'
;


------ 按照3个月内销量标准差分级
CREATE table uat.st_js_01 AS 
WITH tb AS (
        SELECT store_code,ds,SUM(real_qty) AS real_qty
        FROM alg_prd.ods_forecast_sale_table_basedata_fix_di AS a
        WHERE ds >= '${bizdate_90}'
        AND real_qty > 0
        AND EXISTS (SELECT 1 FROM cmdm.dim_pub_store_basic AS st 
                    WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                      AND a.store_code = st.store_code 
                      AND store_status_name = '营业'
                    )
        GROUP BY store_code,ds
)
,tb2 AS (
        SELECT store_code,ROUND(stddev(real_qty),2) AS st_real_qty
            ,1 AS rn
        FROM tb 
        GROUP BY store_code
)
,tb3 AS (
    SELECT store_code
            ,st_real_qty
            ,row_number() OVER (PARTITION BY rn ORDER BY st_real_qty ASC) st_rn 
        FROM tb2
) 
SELECT store_code
      ,st_real_qty
      ,st_rn
      ,(SELECT COUNT(1) FROM tb2) AS st_cot
      ,CASE WHEN st_rn < (SELECT COUNT(1) FROM tb2)/3 THEN 1
            WHEN st_rn < (SELECT COUNT(1) FROM tb2)/3*2 THEN 2
        ELSE 3
        END AS pm
FROM tb3
;

SELECT pm,count(1)
FROM uat.st_js_01
GROUP BY pm
;



------ 按照3个月内日均销量标准差分级
CREATE table uat.st_js_02 AS 
WITH tb AS (
        SELECT store_code,SUM(real_qty)/COUNT(DISTINCT ds) AS qty_day
            ,1 AS rn
        FROM alg_prd.ods_forecast_sale_table_basedata_fix_di AS a
        WHERE ds >= '${bizdate_90}'
        AND real_qty > 0
        AND EXISTS (SELECT 1 FROM cmdm.dim_pub_store_basic AS st 
                    WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                      AND a.store_code = st.store_code 
                      AND store_status_name = '营业'
                    )
        GROUP BY store_code
) 
,tb3 AS (
    SELECT store_code
            ,qty_day
            ,row_number() OVER (PARTITION BY rn ORDER BY qty_day DESC) st_rn 
        FROM tb
) 
SELECT store_code
      ,qty_day
      ,st_rn
      ,(SELECT COUNT(1) FROM tb) AS st_cot
      ,CASE WHEN st_rn < (SELECT COUNT(1) FROM tb)/3 THEN 1
            WHEN st_rn < (SELECT COUNT(1) FROM tb)/3*2 THEN 2
        ELSE 3
        END AS pm
FROM tb3
;

----酒水A类品

SELECT store_code,ROUND(stddev(real_qty),2)
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds >= '${bizdate_90}'
  AND model = 'final'  
  AND EXISTS(SELECT 1
        FROM alg_prd.dwd_itm_dish_level_abc_wi
        WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_wi')
        AND dish_type_children_name IN ('其他酒类','啤酒','白酒','红酒','饮料')
        AND is_abc = 'A' )
GROUP BY store_code
;


SELECT date_sub(to_date('20240619','yyyymmdd'), 7) AS last_week_sunday;
SELECT date_sub(to_date('20240619','yyyymmdd'), cast(dayofweek(to_date('20240619','yyyymmdd')) as bigint) - 1 + 7) AS last_week_sunday;
SELECT date_sub(to_date('20240623','yyyymmdd'), (dayofweek(to_date('20240623','yyyymmdd')) + 5) % 7) AS last_week_sunday;