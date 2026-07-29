--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2024-12-06 19:26:02
--创建者:李泰航-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_material_check_simple_df
PARTITION (ds='${bizdate}')
SELECT city_name, store_code, material_code, 1 as is_recommend
from alg_prd.ads_algo_material_recommend_check_df
WHERE SUBSTR(ds,1,8)='${bizdate}'
and SUBSTR(ds,9,2) = 11
