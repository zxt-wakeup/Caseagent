select store_code,store_name,longitude,latitude 
from uat.liuj_store_temp_01 
;

SELECT store_code,store_name,longitude,latitude 
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20240709
  AND store_status_name = '营业'
  AND store_type = '大陆'
ORDER BY store_code
;

SELECT store_name
FROM alg_prd.ods_store_around_poi_mf
WHERE ds = 20240709
  group by store_name