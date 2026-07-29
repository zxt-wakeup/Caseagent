SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025051511
  AND store_name = '无锡新三店'

SELECT deliver_date,count(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025051511
  AND status IN (0,3)
GROUP BY deliver_date

SELECT *
FROM alg_prd.ads_material_recommend_num_di
WHERE ds = 20250516 
  --AND shopid = '675FB371ACD2458D000163E32A492002'
  AND store_code = '116210'
  AND material_code = '3010633'


SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20250514

SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds >= 2025051611
  AND store_name LIKE '%武汉五十五店%'
  AND material_code = '4050577'

SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds >= 2025051611
  AND store_name LIKE '%忻州品牌一店%'
  AND material_code = '3010633'
 
SELECT WEEKOFYEAR(TO_DATE('20250516', 'yyyymmdd')) AS week_number;


SELECT *
FROM uds.ads_supply_scm_material_unit_conversion_view_df
WHERE ds = 20250515
  AND material_code = '3010633'