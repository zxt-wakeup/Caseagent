--odps sql 
--********************************************************************--
--创建时间:2024-04-22 16:40:34
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
            SELECT unit_code,MAX(unit_name) AS unit_name
        FROM alg_prd.src_jxc_scm_unit_df
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
        GROUP BY unit_code
)
INSERT OVERWRITE TABLE alg_prd.ads_supply_scm_material_unit_conversion_change_df_v2 PARTITION (ds = '${bizdate}')
SELECT  a.material_code,
        a.material_name,
        a.material_base_unit_code,
        a.material_unit_code,
        a.unit_denominator,
        a.unit_molecule,
        tb1.unit_name AS material_unit_name,
        tb2.unit_name AS material_base_unit_name
FROM uds.ads_supply_scm_material_unit_conversion_view_df AS a
LEFT JOIN tb AS tb1
       ON a.material_unit_code = tb1.unit_code
LEFT JOIN tb AS tb2
       ON a.material_base_unit_code = tb2.unit_code
WHERE a.ds = '${bizdate}'
  AND EXISTS(SELECT 1
                FROM uds.ads_supply_scm_material_unit_conversion_view_df AS b
                WHERE b.ds = '${yestday}'
                  AND a.material_code = b.material_code
                )
  AND NOT EXISTS(SELECT 1
                FROM uds.ads_supply_scm_material_unit_conversion_view_df AS b
                WHERE b.ds = '${yestday}'
                  AND a.material_code = b.material_code
                  AND a.material_unit_code = b.material_unit_code
                )
;

SELECT *
FROM alg_prd.ads_supply_scm_material_unit_conversion_change_df_v2
WHERE ds = 20240421
;