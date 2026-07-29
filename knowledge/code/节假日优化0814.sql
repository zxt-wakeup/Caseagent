
------------------验证结果
select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds = '20240810'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty)*1.3 AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240810'
              AND ds = '20240809'
              --AND ds <= '20240629'  
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;

SELECT * 
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025081411'
  AND store_name = '上海一百一十三店'
  AND material_code = '4025252'


WHEN GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.material_status') = -1 

SELECT * FROM alg_prd.ads_material_recommend_num_di
WHERE ds = '20250814'
  AND shopname = '上海一百一十三店'
  AND material_code = '4025252'
  ;
  
select * from cmdm.dim_pub_store_basic where ds = 20250813;

SELECT * FROM alg_prd.ads_material_recommend_num_di
WHERE ds = '20250811'
  AND shopname = '上海一百一十三店'
  AND material_code = '4025252'


SELECT *
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20250813
  AND store_code = '128584'
  AND material_code = '4025252'

SELECT *
FROM alg_prd.dwd_dish_status_df
WHERE ds = 20250813
  AND store_code = '128584'
  AND material_code = '4025252'

SELECT *
FROM alg_prd.dwd_strategy_inputdata_merge_di
WHERE ds = 2025081411
  AND pos_store_id = '6557912B8656C6E8000163E32A49201A'
  AND material_code = '4025252'

SELECT *
FROM alg_prd.dwd_strategy_inputdata_sealstock_normal_remake
WHERE ds = 2025081411
  AND pos_store_id = '6557912B8656C6E8000163E32A49201A'
  AND material_code = '4025252'

SELECT *
FROM alg_prd.ads_openstore_material_df
WHERE ds = 2025081411
  AND pos_store_id = '6557912B8656C6E8000163E32A49201A'
  AND material_code = '4025252'

SELECT *
FROM alg_prd.dwd_strategy_inputdata_remake
WHERE ds = 2025081311
  AND pos_store_id = '6557912B8656C6E8000163E32A49201A'
  AND material_code = '4025252'

   

------------------验证结果
select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds = '20240501'
--AND ds <= '20240629'  
--AND store_code = '100704'
AND real_qty > 0
AND forecast_qty > 0
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240501'
              AND ds = '20240430'
              --AND ds <= '20240629'  
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;




------------------验证结果
select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds = '20240502'
--AND ds <= '20240629'  
--AND store_code = '100704'
AND real_qty > 0
AND forecast_qty > 0
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240502'
              AND ds = '20240501'
              --AND ds <= '20240629'  
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;



------------------验证结果
select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds = '20240503'
--AND ds <= '20240629'  
--AND store_code = '100704'
AND real_qty > 0
AND forecast_qty > 0
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240503'
              AND ds = '20240502'
              --AND ds <= '20240629'  
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;



------------------验证结果
select  AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
    
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT a.store_code,a.adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a
WHERE MODEL = 'final'
AND a.ds = '20240504'
AND a.calc_date_t = '0'
--AND ds <= '20240629'  
--AND store_code = '100704'
AND real_qty > 0
AND forecast_qty > 0
    GROUP BY a.store_code,a.adb_time
    ) a    
   JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240504'
              AND ds = '20240503'
              --AND ds <= '20240629'   
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
;


------------------验证结果
select  adb_time
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di 
WHERE MODEL = 'final'
AND ds = '20240505'
AND calc_date_t = '0'
--AND ds <= '20240629'  
--AND store_code = '100704'
AND real_qty > 0
AND forecast_qty > 0
    GROUP BY store_code,adb_time
    ) a    
   JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20240505'
              AND ds = '20240504'
              --AND ds <= '20240629'   
              AND source = 'holiday_on1'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;


------------------验证结果
select  --adb_time,
    AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"

    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds IN ('20240505','20240504','20240503','20240502','20240501')
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code,forecast_date
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = replace(substr(dateadd(to_date(ds, 'yyyymmdd'), +1, 'dd'),1,10),'-','') 
              AND ds IN ('20240430','20240504','20240503','20240502','20240501')
              --AND ds <= '20240629'  
              AND source = 'holiday_on1'
            GROUP BY store_code,forecast_date
              ) b ON a.store_code = b.store_code
              AND a.adb_time = b.forecast_date
--group by adb_time
;

SELECT replace(substr(dateadd(to_date('20240505', 'yyyymmdd'), -1, 'dd'),1,10),'-','') 
