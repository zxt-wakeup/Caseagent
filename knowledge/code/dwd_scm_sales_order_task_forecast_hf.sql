--odps sql 
--********************************************************************--
--创建时间:2023-08-14 17:16:20
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

--全品类 非果蔬保鲜
INSERT OVERWRITE TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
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
        ,(SELECT MIN(deliver_date) FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
        AND type IN ('experiment02','experiment01') AND status IN ('0','3')
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,'${todayhh}'
FROM    
    (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
;

--果蔬保鲜
INSERT INTO TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
SELECT  b.shop_id
        ,b.store_name AS  shop_name
        ,b.material_code
        ,b.material_name
        ,a.source_code
        ,IF(a.recommend REGEXP '^[-+]?[0-9]*\\.?[0-9]+$',a.recommend,0) AS recommend
        ,a.recommend_unit
        ,'' AS recommend_unit_code
        ,a.bussiness_type
        ,a.version || '1' AS version
        ,(SELECT MIN(deliver_date) FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
        AND type IN ('vegetable') AND status IN ('0','3')
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,'${todayhh}'
FROM    
    (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
    AND type IN ('vegetable') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
;

--早截单核查表为昨天
INSERT INTO TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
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
        ,(SELECT MIN(deliver_date) FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
        AND type IN ('cutorder') AND status IN ('0','3')
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,'${todayhh}'
FROM    
    (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
    AND type IN ('cutorder') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '${bizdate}') b  
ON  a.data_id = b.data_id 
;



INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag PARTITION (type = 'scm_sales_order_task_forecast')
SELECT 
    'scm_sales_order_task_forecast' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.dwd_scm_sales_order_task_forecast_hf
WHERE 
    ds = '${todayhh}'
GROUP BY
    version
;
