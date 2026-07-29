

----1 2

SELECT coach_name AS "大区"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,ROUND(ABS(SUM(a.real_qty)-SUM(a.forecast_qty))/SUM(real_qty),2) AS "店均偏差率"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.ds >= 20240110
  AND a.ds <= 20240218
  AND model = 'final'
  AND real_qty > 10 
GROUP BY st.coach_name 
;

SELECT *
FROM cmdm.dim_pub_store_basic AS st
WHERE (city_name LIKE '%上海%'
        OR city_name LIKE '%杭州%'
        OR city_name LIKE '%南京%'
        OR city_name LIKE '%苏州%'
        OR city_name LIKE '%无锡%'
        OR city_name LIKE '%北京%'
        OR city_name LIKE '%广州%'
        OR city_name LIKE '%深圳%'
)
AND store_status_name = '营业'
AND ds = 20240219
;