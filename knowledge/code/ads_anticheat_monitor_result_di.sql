--@exclude_input=alg_prd.dws_anticheat_rule_hi
--@exclude_output=alg_prd.ads_anticheat_monitor_result_v2_hi
--@exclude_output=alg_prd.ads_anticheat_monitor_result_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_input=alg_prd.dws_anticheat_result_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=monitor_transformer_di.py,feature_di.conf;

WITH rule AS
 (SELECT a.ds,
         a.key,
         a.feature,
         a.rule_code,
         a.rule_text,
         a.rule_feature,
         a.execute_code,
         a.execute_msg
    FROM alg_prd.dws_anticheat_rule_hi a
   WHERE a.ds >= '${t-2}'
     AND a.type = 'mbr'
     AND (a.hh = '24' OR a.hh = '25')),
mbr_consume AS
 (SELECT a.ds, a.mbr_id, a.arrival_store_count, a.total_consumption
    FROM uds.ads_mbr_member_gather_df a
   WHERE a.ds >= '${t-2}'),
mbr_score AS
 (SELECT a.ds, a.mbr_id, a.cur_score
    FROM edw_prd.dws_mbr_score_growth_df a
   WHERE a.ds >= '${t-2}'),
result AS
 (SELECT transform(a.*) USING 'python monitor_transformer_di.py feature_di.conf' AS ds,
         key,
         feature,
         code,
         rule_code,
         execute_code,
         execute_message
    FROM (SELECT a.*,
                 c.arrival_store_count,
                 c.total_consumption,
                 b.cur_score,
                 '' AS mbr_discount_name
            FROM rule a
            LEFT OUTER JOIN mbr_score b
              ON b.mbr_id = a.key
             AND b.ds = a.ds
            LEFT OUTER JOIN mbr_consume c
              ON c.mbr_id = a.key
             AND c.ds = a.ds) a)

INSERT OVERWRITE TABLE alg_prd.ads_anticheat_monitor_result_v2_hi PARTITION(type, ds, hh)
SELECT UUID() AS data_id,
       a.key,
       a.feature,
       a.code,
       a.rule_code,
       a.execute_code,
       a.execute_message,
       a.ds AS adb_time,
       '24' AS adb_hour,
       'hour',
       TO_DATE(a.ds, 'yyyymmdd') AS data_time,
       getdate() AS etl_time,
       'mbr_v2' AS type,
       a.ds,
       '24' AS hh
  FROM result a
