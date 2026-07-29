--@exclude_input=alg_prd.ads_algo_material_avg_dailysales_df
--@exclude_output=alg_prd.alg_backflow_flag
--odps sql 
--********************************************************************--
--创建时间:2023-02-13 18:37:34
--创建者:刘杰 
--所属主题：
--功能说明：七日均销版本号
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag PARTITION (type = 'stock_opengoods_dailysales')
SELECT 
    'stock_opengoods_dailysales' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.ads_algo_material_avg_dailysales_fix_df
WHERE 
    ds = '${bizdate}'
GROUP BY
    version