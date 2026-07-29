--odps sql 
--********************************************************************--
--创建时间:2025-04-02 16:00:47
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select store_name,material_code,material_name,status,sales_days,data_status 
from alg_prd_dev.ads_algo_material_recommend_check_df
WHERE ds = 2025033115
and sales_days=90 limit 1000


select store_name,material_code,material_name,status,sales_days,data_status 
from alg_prd_dev.ads_algo_material_recommend_check_df
WHERE ds = MAX_PT('alg_prd_dev.ads_algo_material_recommend_check_df')
and sales_days=90 limit 1000


select store_name,material_code,material_name,status,sales_days,data_status
 from alg_prd_dev.ads_algo_material_recommend_check_df
WHERE ds = 2025033115
and material_code='4700060' and store_name in ('长治一店','晋城一店');
