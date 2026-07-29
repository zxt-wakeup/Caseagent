--odps sql 
--********************************************************************--
--创建时间:2026-05-25 18:26:43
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
    SELECT material_code,MAX(material_name) AS material_name
    FROM uds.ads_supply_scm_material_unit_conversion_view_df
    WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
    GROUP BY material_code
)
SELECT xlt.material_code,tb.material_name,b.parent_category_name
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            LEFT JOIN udi.ods_chain_scm_material_category_rel_df as b 
              ON xlt.material_code = b.material_code
             AND b.ds = 20260524
            LEFT JOIN tb
              ON xlt.material_code = tb.material_code
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
;