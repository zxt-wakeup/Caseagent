--odps sql 
--********************************************************************--
--create time:2025-10-15 15:34:49
--********************************************************************--


INSERT OVERWRITE TABLE argo_2.dwd_dish_basck_classify_df PARTITION (ds='${bizdate}')
SELECT a.store_code
        ,a.pos_store_id
      ,MAX(a.store_name) AS store_name
      ,a.dish_code
      ,MAX(a.dish_name) AS dish_name
      ,MAX(b.category_name) AS category_name
      ,b.id AS category_id
        FROM 
            (SELECT a.dish_code,a.relate_id,st.store_code,st.pos_store_id,MAX(st.store_name) AS store_name,MAX(a.dish_name) AS dish_name
            FROM argo_2.ods_jxc_pcm_pro_dish_df AS a
            JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
              ON a.shop_id = st.pos_store_id
             AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            WHERE a.ds = MAX_PT('argo_2.ods_jxc_pcm_pro_dish_df')
              AND a.dish_code IS NOT NULL
              AND a.dr = 'N'
              --AND dish_code = '90001440'
            GROUP BY dish_code,relate_id,store_code,pos_store_id) AS a
        JOIN (SELECT a.category_name,a.level_code,b.dish_relate_id,a.id --获取后台菜品分类
                FROM udi.src_ipms_pro_dish_category_df AS a  --后台管理分类表
                LEFT JOIN udi.src_ipms_pro_dish_category_relate_df AS b --菜品与后台管理分类的关联表
                       ON a.category_code = b.category_code
                      AND b.dr = 'N'
                      AND b.ds = MAX_PT('udi.src_ipms_pro_dish_category_relate_df')
                WHERE a.ds = MAX_PT('udi.src_ipms_pro_dish_category_df')
                  AND a.dr = 'N'
                  AND level_code = '2' --只取2级分类
                  AND b.dish_relate_id IS NOT NULL
                  ) AS b
          ON a.relate_id = b.dish_relate_id 
        GROUP BY a.store_code,dish_code,b.id,a.pos_store_id
;


-- CREATE TABLE IF NOT EXISTS argo_2.dwd_dish_basck_classify_df(
-- 	store_code STRING COMMENT '门店编码',
--     pos_store_id STRING COMMENT '门店id',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 category_name STRING COMMENT '后台分类名称',
-- 	 category_id STRING COMMENT '后台分类id'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品后台分类');