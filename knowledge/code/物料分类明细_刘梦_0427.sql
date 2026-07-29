--海豹后台最新的物料分类明细，保留物料编码、物料名称和一二级分类
--物料编码、物料名称和一二级分类
set odps.sql.hive.compatible=true ;
CREATE TABLE IF NOT EXISTS uat.xxx_20230414 LIFECYCLE 3 AS
SELECT a.material_code AS "物料编码"
      ,b.material_name AS "物料名称"
      ,a.category_id AS "二级编码"
      ,a.category_name AS "二级名称"
      ,a.parent_category_id AS "一级编码"
      ,a.parent_category_name AS "一级名称"
 FROM udi.ods_chain_scm_material_category_rel_df AS a
 LEFT JOIN (SELECT material_code,MAX(material_name) AS material_name
            FROM udi.src_chain_scm_inventory_df
            WHERE ds =20230426
            GROUP BY material_code) AS b
        ON a.material_code = b.material_code
WHERE ds = 20230425
;