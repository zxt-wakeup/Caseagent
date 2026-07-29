--将未来周一至周四与前一周周五数据做平滑

WITH tb1 AS (SELECT store_code
                ,SUM(forecast_qty) AS forecast_qty
            FROM alg_prd.ads_forecast_table_evaluation_di
            WHERE ds = 20240119
            AND model = 'final'
            GROUP BY store_code)
,tb2 AS (SELECT ds,store_code
                ,SUM(forecast_qty) AS forecast_qty
                ,SUM(real_qty) AS real_qty                
            FROM alg_prd.ads_forecast_table_evaluation_di
            WHERE ds >= 20240122
            AND ds <= 20240125
            AND model = 'final'
            GROUP BY ds,store_code)
SELECT tb2.ds
      ,st.city_name
      ,tb2.store_code
      ,st.store_name AS "门店名称"
      ,ROUND(tb2.forecast_qty + 
        IF((tb1.forecast_qty  - tb2.forecast_qty)/3 > 0,(tb1.forecast_qty  - tb2.forecast_qty)/3,0),0)
        AS "修正预测"
      ,tb2.forecast_qty AS "原预测"
      ,tb2.real_qty AS "实际值"
FROM tb2
LEFT JOIN cmdm.dim_pub_store_basic AS st
       ON tb2.store_code = st.store_code
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb1
  ON tb2.store_code = tb1.store_code
;
