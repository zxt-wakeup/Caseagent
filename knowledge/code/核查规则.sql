--odps sql 
--********************************************************************--
--创建时间:2025-04-03 18:11:34
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    'X' AS link_flag
    ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
    ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
    ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
    ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
FROM alg_prd.src_scm_config_field_value_group_df
WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
AND module_type='order_goods_config'
AND status = 0