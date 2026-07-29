--odps sql 
--********************************************************************--
--创建时间:2023-04-14 18:30:08
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
            WHERE ds =20230413
            GROUP BY material_code) AS b
        ON a.material_code = b.material_code
WHERE ds = 20230412
;