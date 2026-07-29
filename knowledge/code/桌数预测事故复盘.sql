
----1 2

WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
select COUNT(1),AVG(a.forecast_qty),AVG(a.real_qty)
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty)
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds IN ('20260506')
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.forecast_qty>a.real_qty
;
