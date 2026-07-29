-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer(
-- 	shop_id STRING COMMENT 'pos门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 source_code STRING COMMENT '蜀海sku',
-- 	 recommend STRING COMMENT '推荐数',
-- 	 recommend_unit STRING COMMENT '推荐单位',
-- 	 recommend_unit_code STRING COMMENT '推荐单位code',
-- 	 bussiness_type STRING COMMENT '是否直送',
-- 	 `version` STRING COMMENT '版本号',
-- 	 deliver_date STRING COMMENT '预计交货日期',
-- 	 parent_category_id STRING COMMENT '一级分类ID',
-- 	 parent_category_name STRING COMMENT '一级分类名称',
-- 	 material_group_id STRING COMMENT '物料集ID'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='核查数据推送es-海豹迁移版本');


-- SELECT COUNT(1) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
--     AND type IN ('experiment02','experiment01') AND status IN ('0','3');

-- SET odps.sql.type.system.odps2 = true;
-- ---------
-- ---------  限制非厦门果蔬保鲜
-- --全品类 非果蔬保鲜
-- INSERT OVERWRITE TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer PARTITION (ds)
-- SELECT  b.shop_id
--         ,b.store_name AS  shop_name
--         ,b.material_code
--         ,b.material_name
--         ,a.source_code
--         ,IF(a.recommend REGEXP '^[-+]?[0-9]*\\.?[0-9]+$',a.recommend,0) AS recommend
--         ,a.recommend_unit
--         ,'' AS recommend_unit_code
--         ,a.bussiness_type
--         ,a.version
--         ,(SELECT MIN(deliver_date) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
--         AND type IN ('experiment02','experiment01') AND status IN ('0','3')
--         ) AS deliver_date
--         ,b.parent_category_id AS parent_category_id
--         ,b.parent_category_name AS parent_category_name
--         ,b.material_replace_code
--         ,'${todayhh}'
-- FROM    
--     (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
--     AND type IN ('experiment02','experiment01') AND status IN ('0','3')
--     ) a 
-- LEFT JOIN 
--     (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
-- ON  a.data_id = b.data_id
-- WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
--                         OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜'));

-- -- 厦门 果蔬保鲜
INSERT OVERWRITE  TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer PARTITION (ds)
SELECT  b.shop_id
        ,b.store_name AS  shop_name
        ,b.material_code
        ,b.material_name
        ,a.source_code
        ,IF(a.recommend REGEXP '^[-+]?[0-9]*\\.?[0-9]+$',a.recommend,0) AS recommend
        ,a.recommend_unit
        ,'' AS recommend_unit_code
        ,a.bussiness_type
        ,concat(a.version,'1')
        ,(SELECT MIN(deliver_date) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
        AND type IN ('vegetable') AND status IN ('0','3')
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,'${todayhh}'
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
    AND type IN ('vegetable') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE b.area  LIKE '%厦门%' AND b.parent_category_name IN ('果蔬','保鲜')
;
--早截单核查表为昨天
-- INSERT INTO TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer PARTITION (ds)
-- SELECT  b.shop_id
--         ,b.store_name AS  shop_name
--         ,b.material_code
--         ,b.material_name
--         ,a.source_code
--         ,IF(a.recommend REGEXP '^[-+]?[0-9]*\\.?[0-9]+$',a.recommend,0) AS recommend
--         ,a.recommend_unit
--         ,'' AS recommend_unit_code
--         ,a.bussiness_type
--         ,a.version
--         ,(SELECT MIN(deliver_date) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
--         AND type IN ('cutorder') AND status IN ('0','3')
--         ) AS deliver_date
--         ,b.parent_category_id AS parent_category_id
--         ,b.parent_category_name AS parent_category_name
--         ,b.material_replace_code
--         ,'${todayhh}'
-- FROM    
--     (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
--     AND type IN ('cutorder') AND status IN ('0','3')
--     ) a 
-- LEFT JOIN 
--     (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '${bizdate}') b  
-- ON  a.data_id = b.data_id;



-- CREATE TABLE IF NOT EXISTS alg_prd.alg_backflow_flag_transfer(
-- 	key STRING,
-- 	 value BIGINT COMMENT '版本号'
-- ) 
-- PARTITIONED BY (`type` STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='算法输出版本号');

INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag_transfer PARTITION (type = 'scm_sales_order_task_forecast')
SELECT 
    'scm_sales_order_task_forecast' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.dwd_scm_sales_order_task_forecast_hf_transfer
WHERE 
    ds = '${todayhh}'
GROUP BY
    version
;





-- SELECT  *
-- FROM    
--     (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' 
--     ) a 
-- LEFT JOIN 
--     (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
-- ON  a.data_id = b.data_id
-- WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
--                         OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜'));

-- SELECT  COUNT(1)
-- FROM    
--     (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' 
--     ) a 
-- LEFT JOIN 
--     (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
-- ON  a.data_id = b.data_id
-- WHERE (area  LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜'));