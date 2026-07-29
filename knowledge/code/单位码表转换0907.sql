CREATE TABLE IF NOT EXISTS alg_prd.dwd_jxc_scm_stock_material_unit_df(
	material_code STRING COMMENT '物料名称code',
	material_name STRING COMMENT '物料名称',
	material_base_unit_code STRING COMMENT '基本单位code',
	material_base_unit_name STRING COMMENT '基本单位名称',
	material_unit_code STRING COMMENT '物料单位code',
	material_unit_name STRING COMMENT '物料单位名称',
	unit_denominator STRING COMMENT '分母',
	unit_molecule STRING COMMENT '分子'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料单位换算表(海豹)');



----自建单位
SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,material_base_unit_name
      ,material_unit_code
      ,material_unit_name
      ,unit_denominator
      ,unit_molecule
FROM udi.ods_chain_scm_stock_material_unit_df AS a
WHERE ds = MAX_PT('udi.ods_chain_scm_stock_material_unit_df')
UNION 
----海豹单位转换
SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,material_base_unit_name
      ,material_unit_code
      ,material_unit_name
      ,unit_denominator
      ,unit_molecule
FROM udi.src_scm_material_unit_conversion_df AS b 
WHERE b.ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
  AND NOT EXISTS(SELECT 1
                   FROM udi.ods_chain_scm_stock_material_unit_df AS a
                  WHERE a.ds = MAX_PT('udi.ods_chain_scm_stock_material_unit_df')
                    AND a.material_code = b.material_code
                    AND a.material_base_unit_code = b.material_base_unit_code
                    AND a.material_unit_code = b.material_unit_code
                )
;



SELECT *
FROM udi.src_scm_material_unit_conversion_df
WHERE ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
;



----替换-----
----老-------
edw_prd.dws_itm_scm_material_unit_conversion_df
----新-------
alg_prd.dwd_jxc_scm_stock_material_unit_df

SELECT
  material_code,
  material_name,
  material_base_unit_code,
  material_unit_code,
  unit_denominator,
  unit_molecule,
  etl_time,
  ds
 FROM edw_prd.dws_itm_scm_material_unit_conversion_df
 WHERE ds = '20230906'
 AND material_code = '4000350'
 ;

 SELECT
  material_code,
  material_name,
  material_base_unit_code,
  material_base_unit_name,
  material_unit_code,
  material_unit_name,
  unit_denominator,
  unit_molecule,
  ds
 FROM alg_prd.dwd_jxc_scm_stock_material_unit_df
 WHERE ds = '20230906' 
 AND material_code = '4000350'
 ;