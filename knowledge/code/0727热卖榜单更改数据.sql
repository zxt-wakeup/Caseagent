SELECT *
FROM alg_prd.ads_dish_recommend_hot_list_di_test
WHERE ds = '20230801'
;



SELECT *
FROM alg_prd.ads_dish_recommend_hot_list_di_test
WHERE ds = 20230801
;


SELECT *
FROM cmdm.dim_itm_dish 
WHERE ds = 20230726
  AND dish_name = '西式牛滑'
  AND store_name like '%西安%'
;
-----新建测试库数据
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_hot_list_di_test PARTITION (ds= '${curdate}')
SELECT '5D5D60CC1D6C78F7000163E2C00F2001'
      ,'新UI-全国级-榜单测试'
      ,''
      ,'1'
      ,'09010015'
      ,50
      ,100000
      ,'7.26.2'
      ,'20230725'
      ,1
      ,'2023-07-27 10:20:25'
UNION ALL 
SELECT '5D5D60CC1D6C78F7000163E2C00F2001'
      ,'新UI-全国级-榜单测试'
      ,''
      ,'1'
      ,'11010011'
      ,30
      ,99999
      ,'7.26.2'
      ,'20230725'
      ,2
      ,'2023-07-27 10:20:25'
UNION ALL 
SELECT list_code,
  list_name,
  store_code,
  list_level,
  dish_code,
  sales_price,
  sales_qty,
  version,
  adb_time,
  rn,
  etl_time
FROM alg_prd.ads_dish_recommend_hot_list_di_test
WHERE ds = '20230727'
  AND rn NOT IN ('1','2')
;


-----20230801 新建测试库数据
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_hot_list_di_test PARTITION (ds= '${curdate}')
SELECT '5D9568C573138BDB000163E2C00F2000'
      ,'测试热卖榜单--王俊豪'
      ,''
      ,'1'
      ,'09030119'
      ,50
      ,1000000
      ,'8.1.2'
      ,'20230730'
      ,1
      ,'2023-08-01 12:03:24'
UNION ALL 
SELECT list_code,
  list_name,
  store_code,
  list_level,
  dish_code,
  sales_price,
  sales_qty,
  version,
  adb_time,
  rn,
  etl_time
FROM alg_prd.ads_dish_recommend_hot_list_di_test
WHERE ds = '20230801'
  AND rn <> '1'
;

SELECT *
FROM alg_prd.ads_dish_recommend_hot_list_di_test
WHERE ds = '20230801'
;