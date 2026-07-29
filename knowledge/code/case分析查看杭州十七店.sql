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



 --- 看下杭州十七店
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
 where store_name='杭州十七店' and ds = '20250711'  and adb_time='20250712' and capacity='包间' and time>=0 and time<=6;


 ---
 select * FROM edw_prd.dwd_pub_tydc_table_launch_di where ds = '20250705' and store_name='杭州十七店' and position='包间';

 --
  select * FROM edw_prd.dwd_pub_tydc_table_launch_di where ds = '20250712' and store_name='杭州十七店' and position='包间';

  --
   --- 看下杭州十七店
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
 where store_name='杭州十七店' and ds = '20250714' and capacity='包间' and time>=0 and time<=6;


 --
 select * from alg_prd.ads_aggregate_put_in_foundation_di where ds='20250714' and store_name='杭州十七店' and capacity='包间' ;

--
select *  FROM edw_prd.dwd_pub_tydc_table_launch_di
WHERE ds = '20250823' and store_name='西安二十二店';


---
with contrast_tfl as (
select store_code,store_name,sum(table_allowance) as table_allowance,table_type,position,start_time_str,end_time_str,time_slot,template_type,ds
 FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds >= '${month_ago}' and store_name='杭州十七店' and position='包间' 
GROUP BY store_code,store_name,table_type,position,start_time_str,end_time_str,time_slot,template_type,ds),
contrast_tfl2 as(
select *,ROW_NUMBER() OVER (PARTITION BY store_code,store_name,table_type,position,start_time_str,end_time_str,time_slot,template_type ORDER BY ds DESC) AS rn1 from contrast_tfl)
select * from contrast_tfl2 where rn1=1;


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
 where store_name='杭州十七店' and ds = '20250711' and capacity='2~4人桌' and time>=18 and time<=20;

 ---
select * FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds = '20250705' and store_name='杭州十七店' and position='大厅';
---

select * FROM    alg_prd.dwd_put_in_foundation_di a
WHERE ds='20250705' and store_name='杭州十七店' and capacity='2~4人桌' and time>=18 and time<=20;
--

--
 select * from alg_prd.ads_aggregate_put_in_foundation_di where ds='20250711' and store_name='杭州十七店' and capacity='包间';

---
SELECT  *
FROM    alg_prd.ads_monitor_summary_aipush_di_new
WHERE   ds = '20250713' and capacity='2~4人桌' and store_name='杭州十七店'
;

---
SELECT  *
FROM    alg_prd.ads_monitor_summary_aipush_di_new
WHERE   ds = '20250712' and capacity='包间' and store_name='杭州十七店'
;

---
select * from edw_prd.dws_mbr_pos_bill_di
where ds='20250712' and store_name='杭州十七店' and is_area_room = 1;

-- 
select * from edw_prd.dws_mbr_pos_bill_di
where ds='20250710' and store_name='杭州十七店' and is_area_room = 1;

--

---
SELECT  *
FROM    alg_prd.ads_monitor_summary_aipush_di_new
WHERE   ds = '20250705' and capacity='包间' and store_name='杭州十七店';

---
select ds,HOUR(bill_time),COUNT(1) from edw_prd.dws_mbr_pos_bill_di
where ds>='20250705' and store_name='杭州十七店' and person_cou<=4 GROUP BY ds,HOUR(bill_time);

--
SELECT
  mbr_id,
  busi_date,
  belong_store_code,
  belong_city_name,
  belong_province_name,
  bill_cou,
  last_bill_time,
  belong_store_name,
  ds
 FROM edw_prd.dws_mbr_belong_df
 WHERE ds = '20250901' and mbr_id in 
 ('576533350142108316',
 '576533350139601456',
 '576533324368063786',
 '576533350137386550',
 '576533341550996275',
 '576533322219213330',
 '576533341549594363',
 '576533352285526555',
 '576533347989446412',
 '576533320076858102');