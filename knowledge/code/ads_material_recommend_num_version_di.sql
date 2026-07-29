--@exclude_input=alg_prd.ads_material_recommend_num_result_di
--@exclude_input=alg_prd.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2023-01-09 11:13:11
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：算法版本号表
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag PARTITION (type = 'stock_opengoods_forecast')
SELECT 
    'stock_opengoods_forecast' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.ads_material_recommend_num_result_di
WHERE 
    ds = '${today}'
GROUP BY
    version
;
