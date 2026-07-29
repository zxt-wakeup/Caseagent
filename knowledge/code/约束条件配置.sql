--odps sql 
--********************************************************************--
--创建时间:2023-09-26 19:06:03
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- udi_dev.src_chain_scm_prediction_rule_df
-- udi.src_chain_scm_prediction_df
select 
pr.id,
pr.name, -- 约束名称
pr.type,   --约束类型code
pr.unit,  --约束单位code
pr.supplier, --供应商
pr.area, --区域列表
pr.shop, --门店列表
pr.category, --物料分类列表
pr.temperature_range, --温区列表
pr.material, --物料列表
pr.exclude_material, --物料黑名单
pr.params, --约束参数
pr.condition_text, --约束条件
pr.condition_value,  --约束值
pr.priority,  --优先级
pr.shop_split
,pr.material_split,pr.create_time,pr.update_time,pr.creator,pr.modifier,pr.effect_time,pr.expiration_time,pr.dr
from udi.src_chain_scm_prediction_rule_df pr
WHERE 
ds = MAX_PT ('udi.src_chain_scm_prediction_rule_df')
and dr='N'
;

