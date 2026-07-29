
---菜品最终预测 无
SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds >= 20240308
  --AND model = 'lgbm_stats'
  AND calc_date_t = 0
  AND store_code = '122022'
  AND dish_unicode = '1004105'
  AND dish_code = '90001961'
;

---取优先级 11号没数据 12号才有
SELECT *
FROM alg_prd.dwd_forecast_dish_sale_model_di AS a
WHERE ds >= 20240310
  --AND model = 'lgbm_stats' 
  AND store_code = '122022'
  AND dish_unicode = '1004105'
;

--菜品 1004105 门店 天津三十四店 122022
----任务 ads_forecast_dish_sale_evaluation_all_di_final
--表 ads_forecast_dish_sale_evaluation_all_di
--
SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20240309
  --AND model = 'lgbm_stats'
  AND calc_date_t = 0
  AND store_code = '122022'
  AND dish_unicode = '1004105'
  AND dish_code = '90001961'
;

--任务 dws_forecast_dish_sale_result_di
--表 alg_prd.dws_forecast_dish_sale_result_di
SELECT *
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = 20240308
  --AND model = 'lgbm_stats' 
  AND store_code = '122022'
  AND dish_unicode = '1004105' 
;


-----------------------
万州一店
菌菇物语拼盘 (90001961)
0315发起  0317上架


--菜品最终预测
SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
WHERE a.ds = '20240317'
AND store_code = '119571'
AND dish_unicode = '1004105'
;


SELECT *
FROM alg_prd.dws_forecast_dish_sale_result_di AS a
WHERE a.ds = '20240317'
AND store_code = '119571'
AND dish_unicode = '1004105'
;


SELECT *
FROM alg_prd.dwd_forecast_dish_sale_model_di AS a
WHERE a.ds = '20240317'
AND store_code = '119571'
AND dish_unicode = '1004105'
;



SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di  AS a
WHERE a.ds = '20240317'
AND store_code = '119571'
AND dish_unicode = '1004105'
AND source='lgbm_new_dish'