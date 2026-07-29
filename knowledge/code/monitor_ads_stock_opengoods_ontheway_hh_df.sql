--odps sql 
--********************************************************************--
--创建时间:2023-01-08 23:58:43
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.monitor_ads_stock_opengoods_ontheway_hh_df PARTITION(ds=${today})
SELECT  
    DISTINCT 
    'stock_opengoods_ontheway' AS key,
    version AS value
FROM alg_prd.ads_stock_opengoods_ontheway_hh_df 
WHERE ds = ${today};