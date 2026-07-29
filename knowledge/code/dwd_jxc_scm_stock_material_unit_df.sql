--odps sql 
--********************************************************************--
--创建时间:2023-09-07 10:53:12
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（海豹单位转换）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_jxc_scm_stock_material_unit_df PARTITION (ds = '${bizdate}')
----自建单位
SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,material_base_unit_name
      ,material_unit_code
      ,material_unit_name
      ,CAST(unit_denominator AS STRING) AS unit_denominator
      ,CAST(unit_molecule    AS STRING) AS unit_molecule
FROM udi.ods_chain_scm_stock_material_unit_df AS a
WHERE ds = MAX_PT('udi.ods_chain_scm_stock_material_unit_df')
UNION 
----海豹单位转换
SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,NVL(material_base_unit_name,unit_name) AS material_base_unit_name 
      ,material_unit_code
      ,material_unit_name
      ,unit_denominator
      ,unit_molecule
FROM udi.src_scm_material_unit_conversion_df AS b 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b1 
        ON  b.material_base_unit_code = b1.unit_code
WHERE b.ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
  AND NOT EXISTS(SELECT 1
                   FROM udi.ods_chain_scm_stock_material_unit_df AS a
                  WHERE a.ds = MAX_PT('udi.ods_chain_scm_stock_material_unit_df')
                    AND a.material_code = b.material_code
                    AND a.material_base_unit_code = b.material_base_unit_code
                    AND a.material_unit_code = b.material_unit_code
                )
;
