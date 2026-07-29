--- leading_time = 1,
select leading_time,deliver_date from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024102915 and store_name = '福州十一店' and  material_name = '金银玉米';
select leading_time,deliver_date from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024103015 and store_name = '福州十一店' and  material_name = '金银玉米';


--- 
select is_open_gyl,is_order_day,store_name,material_name from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds= 2024102815 and store_name = '福州六店' and (parent_category_name='果蔬' OR  parent_category_name='保鲜');
--- 
SELECT
  shop_id,
  shop_name,
  material_code,
  material_name,
  source_code,
  recommend,
  recommend_unit,
  recommend_unit_code,
  bussiness_type,
  version,
  deliver_date,
  parent_category_id,
  parent_category_name,
  material_group_id,
  ds
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer
 WHERE ds = '20241103117' AND  shop_name = '天津十八店' and material_code = '3005346';

 ---
 SELECT
  shop_id,
  shop_name,
  material_code,
  material_name,
  source_code,
  recommend,
  recommend_unit,
  recommend_unit_code,
  bussiness_type,
  version,
  deliver_date,
  parent_category_id,
  parent_category_name,
  material_group_id,
  ds
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer
 WHERE ds = '20241103117' AND  shop_name = '天津十八店' and material_code = '3005346';


--- 
 SELECT
  shop_id,
  shop_name,
  material_code,
  material_name,
  source_code,
  recommend,
  recommend_unit,
  recommend_unit_code,
  bussiness_type,
  version,
  deliver_date,
  parent_category_id,
  parent_category_name,
  material_group_id,
  ds
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer
 WHERE ds = '20241103117' AND  shop_name = '天津十八店' and material_code = '3005346';
---- 
SELECT
  shop_id,
  shop_name,
  material_code,
  material_name,
  source_code,
  recommend,
  recommend_unit,
  recommend_unit_code,
  bussiness_type,
  version,
  deliver_date,
  parent_category_id,
  parent_category_name,
  material_group_id,
  ds
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer
 WHERE ds = '2024110116';
-----
 SELECT  b.shop_id
        ,b.store_name AS  shop_name
        ,b.material_code
        ,b.material_name
        ,a.source_code
        ,IF(a.recommend REGEXP '^[-+]?[0-9]*\\.?[0-9]+$',a.recommend,0) AS recommend
        ,a.recommend_unit
        ,'' AS recommend_unit_code
        ,a.bussiness_type
        ,a.version
        ,(SELECT MIN(deliver_date) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '20241103117'
        AND type IN ('experiment02','experiment01') 
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,'${todayhh}'
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '20241103117' 
    AND type IN ('experiment02','experiment01') 
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
                        OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜'));