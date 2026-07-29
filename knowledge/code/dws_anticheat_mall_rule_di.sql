--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dwd_anticheat_feature_di
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=anticheat_mall_rule_di.py,mall_feature_di.conf;
WITH device AS (
    select 
        key 
        ,feature[0] as mbr_cnt
        ,feature[1] as mall_order_mbr_cnt
        ,feature[2] as mall_order_cnt
        ,feature[3] as pay_score
        ,feature[4] as pay_money
        ,feature[5] as mall_score_order_cnt
        ,feature[6] as mall_money_order_cnt
        ,feature[7] as address        
    FROM
    (
    SELECT 
        key,
        split(feature,"\\|") as feature
    FROM   
        alg_prd.dwd_anticheat_feature_di
    WHERE 
        ds = '${bizdate}'
    AND 
        type = "mall_mobile"
    ) a 
),
rule AS (
    SELECT TRANSFORM(*) using 'python anticheat_mall_rule_di.py' AS 
    key,feature,rule_code,rule_text,rule_feature
    FROM device 
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_rule_hi
PARTITION (type='mall_mobile',ds='${bizdate}',hh='24')
SELECT *,'0','' 
FROM rule
