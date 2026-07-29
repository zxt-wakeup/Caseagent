

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE model = 'final'
  AND ds >= 20230510
  AND store_code = '114672'
  AND dish_unicode = '73274'
;

SELECT ds,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds>=20230518 AND model='final' AND ds<=20230527
GROUP BY ds
;