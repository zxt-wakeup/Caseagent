--odps sql 
--********************************************************************--
--创建时间:2025-03-19 22:54:11
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
 
INSERT OVERWRITE TABLE alg_prd.dwd_strategy_inputdata_merge_di_par_name_null PARTITION(ds='${todayhh}')
 SELECT pos_store_id || material_code
 FROM alg_prd.dwd_strategy_inputdata_merge_di
 WHERE parent_category_name = 'Null'
 AND NVL(parent_category_name,1) <> '成品菜'
 AND ds='${todayhh}'
;