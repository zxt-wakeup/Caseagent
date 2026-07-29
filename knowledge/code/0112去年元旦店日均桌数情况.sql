SELECT a.ds,SUM(real_qty) as real_qty
      ,COUNT(DISTINCT a.store_code) 
FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = 20230102
WHERE a.ds IN ('20221231','20230101','20230102','20231230','20231231','20240101')
group by a.ds
;
SELECT a.ds,SUM(real_qty) as real_qty
      ,COUNT(DISTINCT a.store_code) 
FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = 20240102
WHERE a.ds IN ('20231230','20231231','20240101')
group by a.ds
;