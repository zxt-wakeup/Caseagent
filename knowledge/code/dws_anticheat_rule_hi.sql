--@exclude_output=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_input=edw_prd.dws_mbr_score_growth_df
--@exclude_input=cmdm.dim_mbr_basic
--@exclude_input=uds.ads_mbr_member_gather_df
--@exclude_input=alg_prd.dwd_anticheat_feature_hi
--@exclude_input=alg_prd.logoff
--@exclude_input=alg_prd.data1day
--@exclude_input=alg_prd.dwd_anticheat_feature_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=anticheat_rule_v2_hi.py,feature_hi.conf;
WITH result AS (
      select
      transform(key,feature) using 'python anticheat_rule_v2_hi.py "${ftoday} ${lasthour}:00:00"'
      AS key,feature,rule_code,rule_text,rule_feature
      from alg_prd.dwd_anticheat_feature_hi
      where ds = "${today}"
      and type="mbr"
      and hh = "${lasthour}"   
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_rule_hi PARTITION (type='mbr',ds="${today}",hh="${lasthour}")
SELECT 
  result.key
  ,result.feature
  ,result.rule_code
  ,result.rule_text
  ,result.rule_feature
  ,'0' as execute_code
  ,'' as execute_msg
FROM result