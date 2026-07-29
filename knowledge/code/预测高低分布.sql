with tb AS (
SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds = '20260402'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
)
SELECT COUNT(DISTINCT store_code)
      ,SUM(IF(real_qty < forecast_qty,1,0)) AS "预测比实际高"
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a
WHERE real_qty < forecast_qty




with tb AS (
SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= '20260403'
            AND  ds <= '20260406'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
)
SELECT COUNT(1)
      ,SUM(IF(real_qty > forecast_qty,1,0)) AS "实际比预测高"
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a
WHERE real_qty > forecast_qty



with tb AS (
SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds = '20260404'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
)
SELECT COUNT(1)
      ,SUM(IF(real_qty > forecast_qty,1,0)) AS "实际比预测高"
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a
WHERE real_qty > forecast_qty