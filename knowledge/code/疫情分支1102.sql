
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221019'
              AND ds = 20221017
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221019' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221017' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221017'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;


---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221020'
              AND ds = 20221018
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221020' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221018' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221018'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221021'
              AND ds = 20221019
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221021' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221019' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221019'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;




---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221024'
              AND ds = 20221022
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221024' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221022' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221022'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221025'
              AND ds = 20221023
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221025' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221023' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221023'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221026'
              AND ds = 20221024
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221026' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221024' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221024'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221027' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221025' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221025'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221028' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221026'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221019'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221029' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221027' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221027'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221020'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221030'
              AND ds = 20221028
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221030' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221028' 
                --AND replace(substr(b.d_date,1,10),'-','') = '20221028'
                AND replace(substr(b.d_date,1,10),'-','') >= '20221021'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221031'
              AND ds = 20221029
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221031' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221029' 
                --AND replace(substr(b.d_date,1,10),'-','') = '20221029'
                AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221101'
              AND ds = 20221030
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221101' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221030'
                AND status <> '关闭堂食'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221023'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221102'
              AND ds = 20221031
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221102' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221031' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221031'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221023'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;




SELECT forecast_date,count(1)
FROM alg_prd.dwd_forecast_dish_calssify_model_di
where ds = 20221031
and source = 'lgbm'
group by forecast_date
;



---准确率
select  adb_time,a.dish_type_children_code
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221028' 
AND a.store_code = '101837'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time,a.dish_type_children_code;


 
SELECT count(1),
SUM(CASE WHEN store_code IN (select store_code 
                    from cmdm.dim_pub_store_basic 
                    where ds = 20221022
                    and store_type = '大陆' AND store_status_code = '0') THEN 1 ELSE 0 END) AAA
 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221022' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221022'
;
SELECT count(1),
SUM(CASE WHEN store_code IN (select store_code 
                    from cmdm.dim_pub_store_basic 
                    where ds = 20221026 
                    and store_type = '大陆' AND store_status_code = '0') THEN 1 ELSE 0 END) AAA
 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221026'
;
SELECT *
 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221025' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221025'
                AND store_code IN (select store_code 
                    from cmdm.dim_pub_store_basic 
                    where ds = 20221026 
                    and store_type = '大陆' AND store_status_code = '0')
;





SELECT *
from alg_prd.ads_forecast_dish_calssify_evaluation_di
WHERE ds=20221103
AND model='final'
;