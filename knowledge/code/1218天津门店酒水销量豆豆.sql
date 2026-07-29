
SELECT a.ds
      ,a.store_code
      ,b.store_name
      ,SUM(CASE  WHEN dish_unicode = '70040' THEN sale_quantity ELSE 0 END) "听可乐"
      ,SUM(CASE  WHEN dish_unicode = '70041' THEN sale_quantity ELSE 0 END) "听雪碧"
      ,SUM(CASE  WHEN dish_unicode = '70301' THEN sale_quantity ELSE 0 END) "王老吉"
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a
 JOIN cmdm.dim_pub_store_basic AS b
       ON a.store_code = b.store_code
      AND b.ds = 20231217
      AND b.store_name like '%天津%'
WHERE a.ds > 20231101
  AND a.dish_unicode IN ('70040','70041','70301')
GROUP BY a.ds
      ,a.store_code
      ,b.store_name
;

----外卖菜品销量
SELECT ds
      ,store_name
      
FROM alg_prd.ods_takeaway_forecast_dish_di
WHERE ds >= 20231209
;


SELECT ds
      ,store_name
      ,SUM(CASE  WHEN dish_unicode IN ('1005515','1005945','97622') THEN sale_quantity ELSE 0 END) "听可乐"
      ,SUM(CASE  WHEN dish_unicode = '1005520' THEN sale_quantity ELSE 0 END) "雪碧"
      ,SUM(CASE  WHEN dish_unicode IN ('1005537','1005538','1005672') THEN sale_quantity ELSE 0 END) "王老吉"
FROM alg_prd.ods_takeaway_forecast_dish_di AS a
WHERE a.ds >= 20231209
  --AND (a.dish_name like '%雪碧%' OR a.dish_name like '%可乐%' OR a.dish_name like '%王老吉%')
GROUP BY ds
      ,store_name
;

可乐




王老吉




雪碧

