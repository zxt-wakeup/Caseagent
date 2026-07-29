



---准确率
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221106
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221108'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221109'
              AND ds = 20221107
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221109'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221110'
              AND ds = 20221108
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221110'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221111'
              AND ds = 20221109
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221111'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221112'
              AND ds = 20221110
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221112'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221113'
              AND ds = 20221111
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221113'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221114'
              AND ds = 20221112
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221114'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221115'
              AND ds = 20221113
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221115'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221116'
              AND ds = 20221114
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221116'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221117'
              AND ds = 20221115
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221117'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221118'
              AND ds = 20221116
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221118'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221119'
              AND ds = 20221117
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221119'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221120'
              AND ds = 20221118
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221120'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221121'
              AND ds = 20221119
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221121'  
AND a.store_code in (select store_code
    from cmdm.dim_pub_store_basic 
    where ds = 20221105
    and store_type = '大陆'
    AND city_name LIKE '%上海%')
group by adb_time

;
--------------整体

---准确率
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221107'
              AND ds = 20221105
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221107'  
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221106
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221108'  
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221109'
              AND ds = 20221107
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221109'  
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221110'
              AND ds = 20221108
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221110'  
--AND a.dish_type_children_code = '19999'
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221111'
              AND ds = 20221109
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221111'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221112'
              AND ds = 20221110
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221112'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221113'
              AND ds = 20221111
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221113'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221114'
              AND ds = 20221112
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221114'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221115'
              AND ds = 20221113
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221115'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221116'
              AND ds = 20221114
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221116'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221117'
              AND ds = 20221115
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221117'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221118'
              AND ds = 20221116
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221118'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221119'
              AND ds = 20221117
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221119'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221120'
              AND ds = 20221118
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221120'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221121'
              AND ds = 20221119
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221121'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221122'
              AND ds = 20221120
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221122'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221123'
              AND ds = 20221121
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221123'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221124'
              AND ds = 20221122
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221124'  
group by adb_time
union all
select  adb_time AS "业务时间"
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221125'
              AND ds = 20221123
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221125'
group by adb_time
;


--------综合偏差率大
select  adb_time AS "业务时间",a.store_code,a.dish_type_children_code
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221107'
              AND ds = 20221105
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221107' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
AND a.a.real_qty > 5
group by adb_time,a.store_code,a.dish_type_children_code
order by SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) desc




select  adb_time AS "业务时间",c.city_name,COUNT(DISTINCT a.store_code) "门店数量",c.store_code,c.store_name
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221107'
              AND ds = 20221105
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    JOIN (select store_code,store_name,city_name
            from cmdm.dim_pub_store_basic 
            where ds = 20221105
            AND city_name like '佛山%'
            and store_type = '大陆') c
            ON c.store_code = a.store_code
WHERE MODEL = 'lgbm'
AND ds = '20221107' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
AND c.city_name like '佛山%'
--AND a.store_code = '118974'
group by adb_time,c.city_name,c.store_code,c.store_name
;

SELECT * 
FROM alg_prd_dev.dwd_forecast_dish_calssify_features_di 
WHERE store_code = '118974'
AND type = '0301'
AND ds = 20221105
;

SELECT COUNT(1) FROM alg_prd.dwd_forecast_dish_calssify_model_di WHERE ds='20221117' AND source='lgbm'



SELECT *
FROM alg_prd_dev.dwd_forecast_dish_calssify_features_di  a           
join (select store_code,store_name,city_name
            from cmdm.dim_pub_store_basic 
            where ds = 20221105
            AND city_name like '佛山%'
            and store_type = '大陆') b
ON a.store_code = b.store_code
where ds = 20221105
AND type = 0301
AND a.store_code = '101263';


-----挑出20221108日预测门店查看
select  adb_time AS "业务时间",c.city_name,COUNT(DISTINCT a.store_code) "门店数量",c.store_code,c.store_name
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221105
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    JOIN (select store_code,store_name,city_name
            from cmdm.dim_pub_store_basic 
            where ds = 20221106
            AND city_name like '佛山%'
            and store_type = '大陆') c
            ON c.store_code = a.store_code
WHERE MODEL = 'lgbm'
AND ds = '20221108' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
AND c.city_name like '佛山%'
--AND a.store_code = '118974'
group by adb_time,c.city_name,c.store_code,c.store_name
;

----查找1108佛山一百零六店菜品分类预测结果
select  adb_time AS "业务时间",c.city_name,c.store_code,c.store_name,a.dish_type_children_code
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221105
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    JOIN (select store_code,store_name,city_name
            from cmdm.dim_pub_store_basic 
            where ds = 20221106
            AND city_name like '佛山%'
            and store_type = '大陆') c
            ON c.store_code = a.store_code
WHERE MODEL = 'lgbm'
AND ds = '20221108' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
AND c.city_name like '佛山%'
AND a.store_code = '122179'
group by adb_time,c.city_name,c.store_code,c.store_name,a.dish_type_children_code
;


----查找佛山一百零六店1108预测特征
SELECT *
FROM alg_prd_dev.dwd_forecast_dish_calssify_features_di
WHERE store_code = '112198'
AND ds = 20221106

-----佛山历史销量
SELECT a.ds,a.dish_type_children_code,a.area_city_id
    ,SUM(CASE WHEN NVL(a.qty,0) > NVL(b.qty,0) THEN 1 ELSE 0 END) zxsl
    ,SUM(CASE WHEN NVL(a.qty,0) > NVL(b.qty,0) THEN 1 ELSE 0 END)/COUNT(1) AS zxzb
    ,SUM(CASE WHEN NVL(a.qty,0) < NVL(b.qty,0) THEN 1 ELSE 0 END)/COUNT(1) AS fxzb
    ,SUM(CASE WHEN NVL(a.qty,0) < NVL(b.qty,0) THEN 1 ELSE 0 END) fxsl
    ,SUM(a.qty)/SUM(b.qty) AS zb
    ,SUM(a.qty)
    ,SUM(b.qty)
    FROM (SELECT 
            a.store_code,b.area_city_id,a.dish_type_children_code,
            a.adb_time AS ds, 
            SUM(a.qty) as qty
        FROM    
            (SELECT 
                store_code,dish_type_children_code,adb_time,qty
            FROM 
                alg_prd.dwd_forecast_dish_classify_reg_fix_di a                         
            WHERE ((a.ds <= '${bizdate}'
                            AND a.ds >= 20220801)
                        OR (replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -14, 'dd'),1,10),'-','') <= a.ds
                        AND replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), 14, 'dd'),1,10),'-','') >=  a.ds
                            )
                        )
            --AND a.store_code = '100644'
            AND a.dish_type_children_code = '19999'
            ) a 
        INNER JOIN 
            (SELECT 
                store_code,area_city_id
            FROM 
                cmdm.dim_pub_store_basic
            WHERE ds = '${yestdate}' 
            AND store_type = '大陆'
            AND city_name like '佛山%'
            ) b
        ON a.store_code = b.store_code
        GROUP BY a.store_code,b.area_city_id,a.dish_type_children_code,a.adb_time
        ) a
        JOIN (SELECT 
                    b.store_code,b.area_city_id,a.dish_type_children_code,
                    a.adb_time AS ds, 
                    SUM(a.qty) as qty
                FROM    
                    (SELECT 
                        store_code,dish_type_children_code,adb_time,qty
                    FROM 
                        alg_prd.dwd_forecast_dish_classify_reg_fix_di a                         
                    WHERE ((a.ds <= '${bizdate}'
                            AND a.ds >= 20220725)
                        OR (replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -21, 'dd'),1,10),'-','') <= a.ds
                        AND replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), 14, 'dd'),1,10),'-','') >=  a.ds
                            )
                        )
                      AND a.dish_type_children_code = '19999'
                    --AND a.store_code = '100644'
                    ) a 
                INNER JOIN 
                    (SELECT 
                        store_code,area_city_id
                    FROM 
                        cmdm.dim_pub_store_basic
                    WHERE ds = '${yestdate}' 
                    AND store_type = '大陆'
                    AND city_name like '苏州%'
                    ) b
                ON a.store_code = b.store_code
                GROUP BY b.store_code,b.area_city_id,a.dish_type_children_code,a.adb_time) b
        ON a.area_city_id = b.area_city_id
        AND a.store_code = b.store_code
        AND a.dish_type_children_code = b.dish_type_children_code
        AND a.ds = replace(substr(dateadd(to_date(b.ds, 'yyyymmdd'), 7, 'dd'),1,10),'-','')
    GROUP BY a.ds,a.dish_type_children_code,a.area_city_id
    ;

