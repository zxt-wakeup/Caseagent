--odps sql 
--********************************************************************--
--创建时间:2024-07-30 14:07:46
--创建者:刘杰 
--所属主题：
--功能说明：找到订货策略中异常的case
--加工逻辑：近7天门店连续加量或减量的物料
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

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
            FROM alg_prd.ads_seal_stock_all_index_di a
            LEFT JOIN (SELECT store_code,
                             material_code,
                             orderdate,
                             GET_JSON_OBJECT(calc_log,
                                             '$.hood.abnormal_fix_log.new_recommend_num_spec_old') *
                             unitmolecule / unitdenominator AS old_recommend,
                             calc_log
                        FROM alg_prd.ads_material_recommend_num_di
                       WHERE ds >= '20240802'
                         AND SUBSTR(version, 9, 2) = '13'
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
  HAVING COUNT(1) = 7),
recommend_diff AS
 (SELECT a.store_code,
         a.material_code,
         max(a.store_name) store_name,
         max(a.material_name) material_name,
         to_json(map_agg(a.ds,
                         a.real_order - NVL(b.old_recommend, recommendnum))) AS recommend_diff
    FROM alg_prd.ads_seal_stock_all_index_di a
    LEFT JOIN (SELECT store_code,
                     material_code,
                     orderdate,
                     GET_JSON_OBJECT(calc_log,
                                     '$.hood.abnormal_fix_log.new_recommend_num_spec_old') *
                     unitmolecule / unitdenominator AS old_recommend,
                     calc_log
                FROM alg_prd.ads_material_recommend_num_di
               WHERE ds >= '20240802'
                 AND SUBSTR(version, 9, 2) = '13'
                 AND GET_JSON_OBJECT(calc_log,
                                     '$.hood.abnormal_fix_log.recommend_abnormal_flag') = '1') b
      ON a.store_code = b.store_code
     AND a.material_code = b.material_code
     AND a.ds = b.orderdate
   WHERE a.ds >= '${biz-7}'
     AND ds <= '${bizdate}'
   GROUP BY a.store_code, a.material_code)

INSERT OVERWRITE TABLE alg_prd_dev.dwd_algo_material_recommend_abnormal_flag_di PARTITION(ds = '${today}')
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
