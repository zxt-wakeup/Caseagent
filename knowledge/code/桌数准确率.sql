
WITH tb AS (
SELECT store_code
      ,CASE --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND type LIKE '%小学%' THEN 1
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%中学%' OR type LIKE '%初中%' OR type LIKE '%高中%') THEN 2
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%大学%' OR type LIKE '%学院%') THEN 3
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%幼儿%' OR type LIKE '%学前%') THEN 4
            WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' THEN 5
        ELSE 0 END AS scho
      ,SUM(CASE WHEN type LIKE '%风景名胜%' AND distance < 500 THEN 1 ELSE 0 END) AS fj
            FROM alg_prd.ods_store_around_poi_mf 
            WHERE ds = MAX_PT('alg_prd.ods_store_around_poi_mf')
      GROUP BY store_code
      ,CASE --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND type LIKE '%小学%' THEN 1
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%中学%' OR type LIKE '%初中%' OR type LIKE '%高中%') THEN 2
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%大学%' OR type LIKE '%学院%') THEN 3
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%幼儿%' OR type LIKE '%学前%') THEN 4
            WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' THEN 5
        ELSE 0 END
            
) 
select 
    a.data_time
    ,COUNT(DISTINCT a.store_code)
    ,a.calc_date_t
    ,a.scho
    ,a.fj
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT a.store_code,data_time,calc_date_t,tb.scho,IF(tb.fj > 0,1,0) AS fj,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN tb 
      ON a.store_code = tb.store_code
    WHERE    
        ds >= 20240608
      AND ds <= 20240710
    AND calc_date_t = 0 
    AND model = 'final'
    GROUP BY a.store_code,data_time,calc_date_t,tb.scho,IF(tb.fj > 0,1,0)
    ) a   
GROUP BY 
    a.data_time
    ,a.calc_date_t
    ,a.scho
    ,a.fj
;



-----------------

WITH tb AS (
SELECT store_code
      ,SUM(CASE --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND type LIKE '%小学%' THEN 1
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%中学%' OR type LIKE '%初中%' OR type LIKE '%高中%') THEN 2
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%大学%' OR type LIKE '%学院%') THEN 3
            --WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND (type LIKE '%幼儿%' OR type LIKE '%学前%') THEN 4
            WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND distance < 380 THEN 1
        ELSE 0 END) AS scho
      ,SUM(CASE WHEN type LIKE '%风景名胜%' AND distance < 380 THEN 1 ELSE 0 END) AS fj
            FROM alg_prd.ods_store_around_poi_mf 
            WHERE ds = MAX_PT('alg_prd.ods_store_around_poi_mf')
            --AND store_code = '100656'
      GROUP BY store_code
            
) 
SELECT COUNT(DISTINCT a.store_code),IF(tb.scho > 0,1,0) AS scho,IF(tb.fj > 0,1,0) AS fj
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN tb 
      ON a.store_code = tb.store_code
    WHERE    
        ds = 20240710
    AND calc_date_t = 0 
    AND model = 'final'
    GROUP BY IF(tb.scho > 0,1,0),IF(tb.fj > 0,1,0)
     
-----------------


select 
    a.data_time
    ,a.calc_date_t 
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT a.store_code,data_time,calc_date_t ,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a 
    WHERE    
        ds >= 20240608
      AND ds <= 20240710
    AND calc_date_t = 0 
    AND model = 'final'
    GROUP BY a.store_code,data_time,calc_date_t 
    ) a   
GROUP BY 
    a.data_time
    ,a.calc_date_t 
;




select 
    a.data_time
    ,a.calc_date_t
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.dwd_forecast_table_model_di 
    WHERE    
        ds = 20230213 
      AND source = 'lgbm_0725'
      AND forecast_date = 
    GROUP BY store_code,data_time,calc_date_t
    ) a   
GROUP BY 
    a.data_time
    ,a.calc_date_t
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
WHERE MODEL = 'lgbm'
AND ds = '20230828'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230828'
              AND ds = '20230827'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
WHERE MODEL = 'lgbm'
AND ds = '20230829'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230829'
              AND ds = '20230828'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
WHERE MODEL = 'lgbm'
AND ds = '20230830'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230830'
              AND ds = '20230829'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
WHERE MODEL = 'lgbm'
AND ds = '20230831'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty)*1.02 AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230831'
              AND ds = '20230830'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
WHERE MODEL = 'lgbm'
AND ds = '20230901'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty)*0.95 AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230901'
              AND ds = '20230831'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
        alg_prd.ads_forecast_table_evaluation_all_di 
WHERE MODEL = 'lgbm'
AND calc_date_t = '0'
AND ds = '20230904'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty)*0.88 AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230904'
              AND ds = '20230903'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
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
WHERE MODEL = 'lgbm'
AND ds = '20230905'
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a    
    JOIN (SELECT SUM(forecast_qty)*0.95 AS forecast_qty,store_code
              FROM alg_prd.dwd_forecast_table_model_di
              WHERE forecast_date = '20230905'
              AND ds = '20230904'
              --AND ds <= '20240629'  
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time
;




