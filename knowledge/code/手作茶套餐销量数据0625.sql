

--套餐dish_code:1000000186,1000000187
--90000668
--90000563
--起止日期：20230410	20230428

SELECT ds,dish_code,SUM(real_qty)
FROM alg_prd.ods_forecast_dish_package_di AS a 
JOIN (SELECT store_code
      FROM cmdm.dim_pub_store_basic_lite
      WHERE ds = 20230624
        AND store_name LIKE '%西安%') AS b  
  ON a.store_code = b.store_code
WHERE ds >= '20230410'
  AND ds <= '20230428'
  AND type = 'details'
  AND dish_type_children_code = '4568'
  AND act_dish_code IN ('1000000186','1000000187')
GROUP BY ds,dish_code
  ;


SELECT *
FROM alg_prd.ods_forecast_dish_package_di AS a 
JOIN (SELECT store_code
      FROM cmdm.dim_pub_store_basic_lite
      WHERE ds = 20230624
        AND store_name LIKE '%西安%') AS b  
  ON a.store_code = b.store_code
WHERE ds = '20230410'
  AND type = 'details'
  AND dish_type_children_code = '4568'
  AND act_dish_code IN ('1000000186','1000000187')
  --AND store_code = '103473' 
  ;

WITH tb1 AS 
(SELECT ds,a.store_code,b.store_name,IF(a.dish_unicode = '1000222','1000979',a.dish_unicode) AS dish_unicode,SUM(sale_quantity) AS qty
FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
JOIN (SELECT store_code,store_name
      FROM cmdm.dim_pub_store_basic_lite
      WHERE ds = 20230624
        AND store_name LIKE '%西安%') AS b  
  ON a.store_code = b.store_code
WHERE dish_unicode IN ('98106','1000222','1000979')
  AND ds >= 20230315
GROUP BY ds,a.store_code,b.store_name,IF(a.dish_unicode = '1000222','1000979',a.dish_unicode))
,tb2 AS 
(SELECT ds,a.store_code,b.store_name,IF(a.dish_unicode = '1000222','1000979',a.dish_unicode) AS dish_unicode,SUM(real_qty) AS qty
FROM alg_prd.ods_forecast_dish_package_di AS a 
JOIN (SELECT store_code,store_name
      FROM cmdm.dim_pub_store_basic_lite
      WHERE ds = 20230624
        AND store_name LIKE '%西安%') AS b  
  ON a.store_code = b.store_code
WHERE ds >= 20230315
  AND type = 'details'
  AND dish_type_children_code = '4568'
  AND act_dish_code IN ('1000000186','1000000187')
  AND dish_unicode IN ('98106','1000222','1000979')
GROUP BY ds,a.store_code,b.store_name,IF(a.dish_unicode = '1000222','1000979',a.dish_unicode))
SELECT st.ds
      ,st.store_code
      ,st.store_name
      ,NVL(tb1.dish_unicode,tb2.dish_unicode) AS dish_unicode
      ,SUM(NVL(tb1.qty,0)) AS "单品销量"
      ,SUM(NVL(tb2.qty,0)) AS "套餐内销量"
      ,SUM(NVL(tb1.qty,0)) + SUM(NVL(tb2.qty,0)) AS "合计销量"
FROM cmdm.dim_pub_store_basic AS st
LEFT JOIN tb1
       ON tb1.store_code = st.store_code
      AND tb1.ds = st.ds 
LEFT JOIN tb2
       ON tb2.store_code = st.store_code
      AND tb2.ds = st.ds 
WHERE st.ds >= 20230315
  AND st.store_name LIKE '%西安%'
  AND st.store_status_name = '营业'
GROUP BY st.ds,st.store_code,st.store_name,NVL(tb1.dish_unicode,tb2.dish_unicode)
;


SELECT dish_code,dish_unicode
FROM cmdm.dim_itm_dish 
WHERE ds = 20230624
AND dish_code in ('90000668','90000563')
GROUP BY dish_code,dish_unicode;

SELECT *
FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
WHERE dish_unicode = '98106' 
  AND ds >= 20230315