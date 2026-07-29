

------------------验证结果
drop table uat.yy_0819;
create table uat.yy_0819 AS
select  adb_time
    ,st.store_code AS "门店ID"
    ,st.store_name  AS "门店名称"
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合" 
 
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'final'
AND ds LIKE '%2024%'
AND real_qty > 0
--AND ds <= '20240629'  
--AND store_code = '100704'
    GROUP BY store_code,adb_time
    ) a     
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = '20240818'
 AND store_type = '大陆'
 AND store_status_name = '营业'
group by adb_time
    ,st.store_code
    ,st.store_name
;