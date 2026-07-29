--@exclude_input=alg_prd.dwd_anticheat_feature_hi
--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_v2_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_output=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_input=alg_prd.dwd_anticheat_feature_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=anticheat_device_rule_hi.py,device_feature_hi.conf;
WITH device AS (
    select 
        KEY 
        ,feature[0] as device_mbr_cnt
        ,feature[1] as login_store_cnt
        ,feature[2] as login_city_cnt
    FROM
    (
    SELECT 
        key,
        split(feature,"\\|") as feature
    FROM   
      alg_prd.dwd_anticheat_feature_hi
    WHERE 
        ds = ${today}
    and type = "device_today" and hh='24'
    ) a 
),
rule AS (
    SELECT TRANSFORM(*) using 'python anticheat_device_rule_hi.py' AS 
    key,feature,rule_code,rule_text,rule_feature
    FROM device 
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_rule_hi
PARTITION (type='device_today',ds=${today},hh='24')
SELECT *,'0','' 
FROM rule
