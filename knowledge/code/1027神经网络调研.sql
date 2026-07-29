WITH tb AS (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty
            FROM alg_prd.dwd_forecast_table_tf_model_di
            WHERE ds = 20230819
            GROUP BY store_code,ds)
SELECT SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
      ,SUM(a.real_qty)/COUNT(1) AS real_qty
      ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
      ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
      ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
      ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
      ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM tb AS a
;


SELECT *
FROM cmdm.dim_itm_dish 
WHERE ds > 20230920
  AND store_name = '西安十三店'
  AND dish_name = '白桃乌龙味果酒230ml'
;