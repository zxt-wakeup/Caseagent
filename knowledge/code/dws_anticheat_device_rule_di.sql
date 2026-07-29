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
set odps.sql.session.resources=anticheat_device_rule_di.py,device_feature_di.conf;
WITH device AS (
    select 
        KEY 
        ,feature[0] as mbr_cnt
        ,feature[1] as pos_cnt
        ,feature[2] as pos_mbr_cnt
        ,feature[3] as pos_store_cnt
        ,feature[4] as pos_city_cnt
        ,feature[5] as bill_money
        ,feature[6] as coupon_money
        ,feature[7] as coupon_pos_cnt
        ,feature[8] as login_cnt
        ,feature[9] as login_mbr_cnt
        ,feature[10] as login_table_cnt
        ,feature[11] as login_store_cnt
        ,feature[12] as login_city_cnt
        
    FROM
    (
    SELECT 
        key,
        split(feature,"\\|") as feature
        
    FROM   
      alg_prd.dwd_anticheat_feature_di
    WHERE 
        ds = ${bizdate}
    and type = "device"
    ) a where key not like 'iPad%' and feature[1]>1
),
rule AS (
    SELECT TRANSFORM(*) using 'python anticheat_device_rule_di.py' AS 
    key,feature,rule_code,rule_text,rule_feature
    FROM device 
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_rule_hi
PARTITION (type='device',ds=${bizdate},hh='24')
SELECT *,'0','' 
FROM rule
