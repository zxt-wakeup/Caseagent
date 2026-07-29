
SELECT 
    AVG(a.forecast_qty) AS 平均预测值
    ,AVG(b.real_qty) AS 平均实际值
    ,SUM(IF(NVL(a.forecast_qty,0)>NVL(b.real_qty,0),NVL(a.forecast_qty,0)-NVL(b.real_qty,0),0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(NVL(a.forecast_qty,0)<NVL(b.real_qty,0),NVL(b.real_qty,0)-NVL(a.forecast_qty,0),0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(IF(NVL(a.forecast_qty,0)>NVL(b.real_qty,0),NVL(a.forecast_qty,0)-NVL(b.real_qty,0),0))/SUM(real_qty)
    +SUM(IF(NVL(a.forecast_qty,0)<NVL(b.real_qty,0),NVL(b.real_qty,0)-NVL(a.forecast_qty,0),0))/SUM(real_qty)
     AS 综合偏差率
    ,SUM(IF(a.forecast_qty-b.real_qty>5 AND (a.forecast_qty-b.real_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(b.real_qty-a.forecast_qty>5 AND (b.real_qty-a.forecast_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(b.real_qty-a.forecast_qty)>5 AND ABS(b.real_qty-a.forecast_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
    ,COUNT(DISTINCT a.store_code) AS 预测门店数
    ,COUNT(DISTINCT a.dish_unicode) AS 预测菜品数
    ,COUNT(DISTINCT a.store_code || a.dish_unicode) AS 预测店品数
FROM  alg_prd.dwd_forecast_dish_package_model_new_di AS a
INNER JOIN alg_prd.ods_forecast_dish_package_new_di b
 ON a.store_code = b.store_code
AND a.package_dish_code = b.act_dish_code
AND a.dish_unicode = b.dish_unicode
AND a.adb_time = b.ds
AND a.ds = 20230814
AND a.adb_time = 20230815
;