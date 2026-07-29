--odps sql 
--********************************************************************--
--创建时间:2025-09-12 09:50:27
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select * from alg_prd.ads_put_in_learn_store_recommend_time_period_di where 
ds = '20250906' and store_name='上海四十六店';

--
select* from edw_prd.dwd_pub_tydc_table_launch_di 
 WHERE ds = '20250830' AND store_name='上海四十六店';