--odps sql 
--********************************************************************--
--create time:2025-10-20 10:38:54
--********************************************************************--

WITH table_base1 AS
 (SELECT store_code, material_code, flag, shop_id, COUNT(1) AS flag_num
    FROM (SELECT a.store_code,
                 a.material_code,
                 recommendnum,
                 real_order,
                 ds,
                 shop_id,
                 IF(NVL(b.old_recommend, recommendnum) > real_order, -1, 1) AS flag,
                 ROW_NUMBER() OVER(PARTITION BY store_name, a.material_code, IF (NVL(b.old_recommend, recommendnum) > real_order, -1, 1) ORDER BY ds) rn
            FROM argo_2.dwd_jxc_order_sale_stock_all_index_df a
            LEFT JOIN (SELECT store_code,
                             material_code,
                             orderdate,
                             GET_JSON_OBJECT(calc_log,
                                             '$.hood.abnormal_fix_log.new_recommend_num_spec_old') *
                             unitmolecule / unitdenominator AS old_recommend,
                             calc_log
                        FROM argo_2.ads_material_recommend_num_di
                       WHERE ds >= '${biz-7}'
                         AND SUBSTR(version, 9, 2) = '11'
                         AND GET_JSON_OBJECT(calc_log,
                                             '$.hood.abnormal_fix_log.recommend_abnormal_flag') = '1') b
              ON a.store_code = b.store_code
             AND a.material_code = b.material_code
             AND a.ds = b.orderdate
           WHERE ds >= '${biz-7}'
             AND ds <= '${bizdate}'
             AND NVL(b.old_recommend, recommendnum) <> real_order
             AND recommendnum IS NOT NULL)
   GROUP BY store_code,
            material_code,
            flag,
            shop_id,
            TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'), -CAST(rn AS INT), 'dd'),
                    'yyyymmdd')
  HAVING COUNT(1) = 7)
  ,
recommend_diff AS
 (SELECT a.store_code,
         a.material_code,
         max(a.store_name) store_name,
         max(a.material_name) material_name,
         to_json(map_agg(a.ds,
                         a.real_order - NVL(b.old_recommend, recommendnum))) AS recommend_diff
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df a
    LEFT JOIN (SELECT store_code,
                     material_code,
                     orderdate,
                     GET_JSON_OBJECT(calc_log,
                                     '$.hood.abnormal_fix_log.new_recommend_num_spec_old') *
                     unitmolecule / unitdenominator AS old_recommend,
                     calc_log
                FROM argo_2.ads_material_recommend_num_di
               WHERE ds >= '${biz-7}'
                 AND SUBSTR(version, 9, 2) = '11'
                 AND GET_JSON_OBJECT(calc_log,
                                     '$.hood.abnormal_fix_log.recommend_abnormal_flag') = '1') b
      ON a.store_code = b.store_code
     AND a.material_code = b.material_code
     AND a.ds = b.orderdate
   WHERE a.ds >= '${biz-7}'
     AND ds <= '${bizdate}'
   GROUP BY a.store_code, a.material_code)

INSERT OVERWRITE TABLE argo_2.dwd_algo_material_recommend_abnormal_flag_df PARTITION(ds = '${todayhh}')
SELECT a.store_code,
       b.store_name,
       a.material_code,
       b.material_name,
       b.recommend_diff,
       shop_id
  FROM table_base1 a
  LEFT JOIN recommend_diff b
    ON a.store_code = b.store_code
   AND a.material_code = b.material_code;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_algo_material_recommend_abnormal_flag_df(
-- 	store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 recommend_diff STRING COMMENT '近期算法和门店订货偏差值',
-- 	 shop_id STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='每日需修正数据');


