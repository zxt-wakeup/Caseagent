--odps sql 
--********************************************************************--
--创建时间:2025-06-03 15:36:42
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
---
SELECT  ds,COUNT(1)
FROM    alg_prd.ads_monitor_summary_aipush_di_new
WHERE   ds > '${bizdate}'
AND     if_accept = '减量'
AND     tfl_recommend_aggregation - greatest(table_allowance,user_reserve) > greatest(empty_tab_aggregate,0)
GROUP BY ds
;

--
set odps.sql.type.system.odps2 = true;
---
SELECT  ds,COUNT(1)
FROM    alg_prd_dev.ads_monitor_summary_aipush_di_new
WHERE   ds > '${bizdate}'
AND     if_accept = '减量'
AND     tfl_recommend_aggregation - greatest(table_allowance,user_reserve) > greatest(empty_tab_aggregate,0)
GROUP BY ds
;

---
set odps.sql.type.system.odps2 = true;
---
SELECT  tfl_recommend_aggregation - table_allowance - empty_tab_aggregate AS diff,*
FROM    alg_prd_dev.ads_monitor_summary_aipush_di_new
WHERE   ds > '${bizdate}'
AND     if_accept = '减量'
AND     tfl_recommend_aggregation - greatest(table_allowance,user_reserve) > greatest(empty_tab_aggregate,0)
ORDER BY tfl_recommend_aggregation - table_allowance - empty_tab_aggregate  DESC 
;


---- 
 SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250522' and capacity='包间' and time>=17;

 --- 17case分析
 ---- 
 SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250516' and capacity='包间' and time>=17; 
 ---
  ---- 
 SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250516' and capacity='包间' and time>=17; 

 ---
  SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250516' and capacity='包间' and time>=17; 

 ---
 SELECT * from alg_prd.ads_monitor_summary_aipush_di_new
 where ds='20250517' and store_name='西安五十七店' and capacity='包间';
 ---

    SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250517' and capacity='包间' and time>=12; 

 --
   SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250517' and capacity='包间' and time>=12; 
 --

  SELECT * from alg_prd.ads_monitor_summary_aipush_di_new
 where ds='20250518' and store_name='西安五十七店' and capacity='包间';
 

 --- 合肥3店

SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='合肥三店' and ds = '20250517' and capacity='包间' and time>=12; 

 --
   SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='合肥三店' and ds = '20250517' and capacity='包间' and time>=12; 
 ---
    SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250522' and capacity='包间' and time>=12; 
 ---
 

 ---
 


 ---
 
SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='中山七店' and ds = '20250524' and adb_time='20250525' and capacity='8人桌' and time>=19; 

 --
   SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='中山七店' and ds = '20250524'  and adb_time='20250525' and capacity='8人桌' and time>=19; 

 ----
 SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='合肥三店' and ds = '20250524' and adb_time='20250525' and capacity='包间' and time>=18; 

 --
   SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='合肥三店' and ds = '20250524'  and adb_time='20250525' and capacity='包间' and time>=18; 

 ---
  SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250522' and adb_time='20250523' and capacity='包间' and time>=18; 

 --
   SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250522'  and adb_time='20250523' and capacity='包间' and time>=18; 



 ----
  ---
 SELECT * from alg_prd.ads_monitor_summary_aipush_di_new
 where ds>='20250514' and ds<='20250529' and if_reasonable='不合理' and '';

 --
    SELECT
  adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  daytype,
  xs_tfl_recommend_new,
  last_push_day,
  pre_num,
  xs_tfl_last,
  ds
 FROM alg_prd_dev.ads_put_in_learn_store_recommend_di 
 where store_name='西安五十七店' and ds = '20250517'  and adb_time='20250518' and capacity='包间' and time>=12; 