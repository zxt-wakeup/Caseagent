--@exclude_input=alg_prd.dws_anticheat_rule_hi
--@exclude_output=alg_prd.ads_anticheat_monitor_result_v2_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_input=alg_prd.dws_anticheat_result_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=monitor_transformer.py,feature_hi.conf;
with rule AS (
    select
    key
    ,feature
    ,rule_code
    ,rule_text
    ,rule_feature
    ,execute_code
    ,execute_msg
    FROM 
    alg_prd.dws_anticheat_rule_hi
    WHERE 
        ds = '${today}' 
    AND 
        type = 'mbr'
    AND 
        hh = "${lasthour}"
),
mbr_consume AS (
  SELECT 
    mbr_id,
    arrival_store_count,
    total_consumption
  FROM 
    uds.ads_mbr_member_gather_df
  WHERE ds = max_pt("uds.ads_mbr_member_gather_df")
),
mbr_score AS (
  SELECT 
    mbr_id,cur_score
  FROM
    edw_prd.dws_mbr_score_growth_df
  WHERE 
    ds = max_pt("edw_prd.dws_mbr_score_growth_df")
),
result AS (
    select transform(a.*) using 'python monitor_transformer.py feature_hi.conf'
    as key,feature,code,rule_code,execute_code,execute_message
    from (
    select 
        rule.*
        ,arrival_store_count
        ,total_consumption
        ,cur_score
    FROM rule
    LEFT OUTER JOIN mbr_score on rule.key = mbr_score.mbr_id
    LEFT OUTER JOIN mbr_consume on rule.key = mbr_consume.mbr_id
    ) a
)
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_monitor_result_v2_hi
PARTITION (type='mbr_v2',ds='${today}',hh='${lasthour}')
SELECT 
    uuid() AS data_id
    ,result.*
    ,'${today}'   AS  adb_time
    ,'${lasthour}' AS  adb_hour
    ,'hour' AS type
    ,TO_DATE('${today} ${lasthour}','yyyymmdd hh') AS data_time
    ,getdate() AS etl_time
FROM 
    result