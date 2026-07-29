SELECT dish_code,shop_names,available_time_code,replace(substr(update_time,1,10),'-','') AS update_time
,row_number() OVER (PARTITION BY dish_code,shop_names ORDER BY replace(substr(update_time,1,10),'-','') DESC)
FROM udi.src_ipms_wf_dish_combination_flow_df
WHERE ds = '20231128' 
  --AND status = '6'
;

SELECT *
FROM udi.src_ipms_wf_dish_combination_flow_df
WHERE ds = '20231128' 
AND shop_names LIKE '%宝应一店%'