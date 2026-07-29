--odps sql 
--********************************************************************--
--创建时间:2025-03-09 08:50:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT dish_type_children_name,dish_name,sum(forecast_qty) cnt
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds >= '20250101' AND model = 'final' and store_code='123566'
GROUP BY dish_type_children_name,dish_name ORDER BY dish_type_children_name,cnt DESC 


select * from udi.src_chain_scm_prediction_rule_df where ds='20250308'





