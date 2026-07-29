--海豹后台最新的物料分类明细，保留物料编码、物料名称和一二级分类
--物料编码、物料名称和一二级分类
set odps.sql.hive.compatible=true ;
CREATE TABLE IF NOT EXISTS uat.xxx_20230522 LIFECYCLE 3 AS
SELECT a.material_code AS "物料编码"
      ,b.material_name AS "物料名称"
      ,a.category_id AS "二级编码"
      ,a.category_name AS "二级名称"
      ,a.parent_category_id AS "一级编码"
      ,a.parent_category_name AS "一级名称"
 FROM udi.ods_chain_scm_material_category_rel_df AS a
 LEFT JOIN (SELECT material_code,MAX(material_name) AS material_name
            FROM udi.src_chain_scm_inventory_df
            WHERE ds =20230528
            GROUP BY material_code) AS b
        ON a.material_code = b.material_code
WHERE ds = 20230527
;

SELECT *
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds =20230527
  AND material_code IN ('4504463','4517598','4031774')
;

SELECT *
FROM udi.src_chain_scm_inventory_df
WHERE ds =20230528
  AND material_code IN ('4504463','4517598','4031774')
;

SELECT *
FROM alg_prd.ads_algo_material_claim_di
WHERE ds = 202305
  AND store_code = '108200'
;

SELECT *
FROM alg_prd.ads_algo_material_claim_di
WHERE ds = 202305
  AND store_code = '114672'
;


SELECT *
FROM udi.ods_chain_scm_collect_df
WHERE ds = 20230528
  --AND material_code = '4026798'
  AND shop_name = '西安二十六店'