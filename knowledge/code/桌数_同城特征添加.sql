--odps sql 
--********************************************************************--
--创建时间:2022-11-14 14:09:46
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


---准确率 forecast_qty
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
AND ds = '20221103'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221103'
              AND ds = 20221101
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221101
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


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
AND ds = '20221104'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221104'
              AND ds = 20221102
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221102
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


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
AND ds = '20221105'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221105'
              AND ds = 20221103
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221103
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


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
AND ds = '20221106'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221106'
              AND ds = 20221104
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221104
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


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
AND ds = '20221107'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221107'
              AND ds = 20221105
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221105
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all



---准确率 forecast_qty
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
AND ds = '20221108'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221106
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221106
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all

---准确率 forecast_qty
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
AND ds = '20221109'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221109'
              AND ds = 20221107
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221107
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


---准确率 forecast_qty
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
AND ds = '20221110'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221110'
              AND ds = 20221108
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221108
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all

---准确率 forecast_qty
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
AND ds = '20221111'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221111'
              AND ds = 20221109
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221109
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all


---准确率 forecast_qty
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
AND ds = '20221112'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221112'
              AND ds = 20221110
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221110
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221113'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221113'
              AND ds = 20221111
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221111
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221114'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221114'
              AND ds = 20221112
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221112
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221115'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221115'
              AND ds = 20221113
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221116'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221116'
              AND ds = 20221114
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221117'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221117'
              AND ds = 20221115
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221118'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221118'
              AND ds = 20221116
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221119'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221119'
              AND ds = 20221117
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221120'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221120'
              AND ds = 20221118
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221121'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221121'
              AND ds = 20221119
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221122'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221122'
              AND ds = 20221120
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221123'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221123'
              AND ds = 20221121
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221124'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221124'
              AND ds = 20221122
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221125'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221125'
              AND ds = 20221123
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221126'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221126'
              AND ds = 20221124
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221127'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221127'
              AND ds = 20221125
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221128'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221128'
              AND ds = 20221126
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221129'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221129'
              AND ds = 20221127
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
WHERE a.store_code in (select store_code
from cmdm.dim_pub_store_basic 
where ds = 20221113
and store_type = '大陆'
AND city_name LIKE '%北京%')
group by adb_time 
;

------整体


---准确率 forecast_qty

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
AND ds = '20221103'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221103'
              AND ds = 20221101
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all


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
AND ds = '20221104'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221104'
              AND ds = 20221102
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all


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
AND ds = '20221105'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221105'
              AND ds = 20221103
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all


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
AND ds = '20221106'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221106'
              AND ds = 20221104
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all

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
AND ds = '20221107'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221107'
              AND ds = 20221105
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all



---准确率 forecast_qty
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
AND ds = '20221108'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221108'
              AND ds = 20221106
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all

---准确率 forecast_qty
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
AND ds = '20221109'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221109'
              AND ds = 20221107
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all


---准确率 forecast_qty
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
AND ds = '20221110'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221110'
              AND ds = 20221108
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all

---准确率 forecast_qty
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
AND ds = '20221111'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221111'
              AND ds = 20221109
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all


---准确率 forecast_qty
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
AND ds = '20221112'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221112'
              AND ds = 20221110
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221113'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221113'
              AND ds = 20221111
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221114'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221114'
              AND ds = 20221112
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221115'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221115'
              AND ds = 20221113
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code 
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221116'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221116'
              AND ds = 20221114
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221117'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221117'
              AND ds = 20221115
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221118'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221118'
              AND ds = 20221116
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221119'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221119'
              AND ds = 20221117
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221120'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221120'
              AND ds = 20221118
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221121'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221121'
              AND ds = 20221119
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221122'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221122'
              AND ds = 20221120
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221123'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221123'
              AND ds = 20221121
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221124'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221124'
              AND ds = 20221122
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221125'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221125'
              AND ds = 20221123
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221126'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221126'
              AND ds = 20221124
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221127'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221127'
              AND ds = 20221125
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221128'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221128'
              AND ds = 20221126
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
union all
---准确率 forecast_qty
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
AND ds = '20221129'  
    GROUP BY store_code,adb_time
    ) a
    
    LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221129'
              AND ds = 20221127
              AND source = 'lgbm'
            GROUP BY store_code
              ) b ON a.store_code = b.store_code
group by adb_time 
;



---准确率 forecast_qty
select a.adb_time,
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
WHERE MODEL = 'lgbm'
AND ds >= '20221127' 
AND ds <= '20221203'   
    GROUP BY store_code,adb_time
    ) a
    
LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code,forecast_date
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = replace(substr(dateadd(to_date(ds, 'yyyymmdd'), 2, 'dd'),1,10),'-','')
              AND ds >= 20221125
              AND ds <= 20221201
              AND source = 'lgbm' 
            GROUP BY store_code,forecast_date
              ) b ON a.store_code = b.store_code 
              AND a.adb_time = b.forecast_date
WHERE a.store_code in (select store_code
                        from cmdm.dim_pub_store_basic 
                        where ds = 20221107
                        and store_type = '大陆'
                        AND city_name LIKE '%杭州%')
GROUP BY a.adb_time
;
 


---准确率 forecast_qty
select a.adb_time,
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
WHERE MODEL = 'lgbm'
AND ds >= '20221127' 
AND ds <= '20221203'   
    GROUP BY store_code,adb_time
    ) a
    
LEFT JOIN (SELECT SUM(forecast_qty) AS forecast_qty,store_code,forecast_date
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = replace(substr(dateadd(to_date(ds, 'yyyymmdd'), 2, 'dd'),1,10),'-','')
              AND ds >= 20221125
              AND ds <= 20221201
              AND source = 'lgbm' 
            GROUP BY store_code,forecast_date
              ) b ON a.store_code = b.store_code 
              AND a.adb_time = b.forecast_date
GROUP BY a.adb_time
;
 






 