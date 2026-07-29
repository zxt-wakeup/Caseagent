


  SELECT *
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_model_di
WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')


  SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        fit_ro AS forecast_ratio
        ,version
    FROM alg_prd.ods_forecast_dish_sale_ratio_statistics_di 
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')

  SELECT *
    FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')

  SELECT *
    FROM alg_prd.ods_forecast_dish_sale_statistics_di
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')



----新品

  SELECT *
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')

  SELECT *
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds = 20231210
  AND store_code = '106556'
  AND replace(dish_unicode,'pg_','') IN ('41141','41142')



  