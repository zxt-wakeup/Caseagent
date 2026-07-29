--@exclude_input=alg_prd.dws_anticheat_result_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_result_di 
PARTITION (ds='${bizdate}',type='mbr')
SELECT 
    uuid() AS data_id
    ,key
    ,feature
    ,code
    ,rule_code
    ,'${bizdate}'   AS  adb_time
    ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
FROM 
    alg_prd.dwd_anticheat_feature_di 
WHERE 
    ds = '${bizdate}'
AND 
    type = 'mbr'