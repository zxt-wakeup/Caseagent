drop table if exists uat.hzy_linshi_toufa_a_end3;
CREATE table uat.hzy_linshi_toufa_a_end3 as 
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
 WHERE ds >= '20250412' and adb_time =TO_CHAR(DATEADD(TO_DATE(ds,"yyyymmdd"),2,'dd'),"yyyymmdd") and adb_time>=20250414 and adb_time<=20250420
 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店');

---

--  after optimize
select IF(WEEKDAY(TO_DATE(a.abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0))/COUNT(1) as 采纳率,COUNT(1) as 数量,
sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0)) as 采纳数,
COUNT(1) - sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0)) as 不采纳数
from (select    store_name,
                abd_time,
                month,
                year,
                day_of_week_name,
                weekofyear,
                is_holiday,
                time,
                capacity,
                cast(total_table as int) as total_table,
                real_tabs_num,
                manager_region_name,
                city_name,
                province_name,
                bus_open_date,
                dc_ftl,
                candidate,
                auto_cancel,
                hand_cancel,
                is_candidate_empty,
                is_candidate_empty_rate,
                bt_table_nue,
                open_table_num,
                ftl,
                effect_table,
                effect_ftl,
                cast(xs_tfl as int) as xs_tfl,
                xs_tfl_recommend,
                dc_table_num,
                user_cancel,
                empty_table,
                if_accept,
                if_reasonable,
                ds
     from alg_prd.ads_monitor_summary_aipush_di where ds>=20250414 and ds<=20250420) a 
left JOIN (select adb_time,
                store_code,
                store_name,
                time,
                capacity,
                xs_tfl,
                limit_tfl,
                tfl_dif,
                daytype,
                nvl(xs_tfl_recommend_new,xs_tfl) as xs_tfl_recommend_new, -- 此处xstfl为推荐的
                last_push_day,
                pre_num,
                nvl(xs_tfl_last,xs_tfl) as xs_tfl_last from  uat.hzy_linshi_toufa_a_end3) b
on a.store_name=b.store_name and a.time=b.time and a.abd_time=b.adb_time and a.capacity=b.capacity
 where a.ds>=20250414 and a.ds<=20250420 and a.store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and a.xs_tfl<=a.total_table  GROUP BY IF(WEEKDAY(TO_DATE(a.abd_time,"yyyymmdd")) >= 4,'高峰','低峰');
 
--- 16号重跑下
 drop table if exists UAT.hzy_linshi_toufa_a_end4;
 CREATE  table UAT.hzy_linshi_toufa_a_end4 as 
 select a.store_name,a.abd_time,a.time,a.capacity,a.xs_tfl_recommend as init,b.xs_tfl_recommend_new as xs_tfl_recommend,cast(a.xs_tfl as int) as xs_tfl,a.candidate,a.empty_table,
 cast(a.total_table as int) as total_table,b.xs_tfl_last,b.pre_num,b.last_push_day
from alg_prd.ads_monitor_summary_aipush_di a 
left JOIN (select adb_time,
                store_code,
                store_name,
                time,
                capacity,
                limit_tfl,
                tfl_dif,
                daytype,
                nvl(xs_tfl_recommend_new,xs_tfl) as xs_tfl_recommend_new,
                last_push_day,
                pre_num,
                xs_tfl_last from  uat.hzy_linshi_toufa_a_end3) b
on a.store_name=b.store_name and a.time=b.time and a.abd_time=b.adb_time and a.capacity=b.capacity
 where a.ds>=20250414 and a.ds<=20250420 and a.store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店');
--
select * from uat.hzy_linshi_toufa_a_end4;




--
select IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),
        sum(if(candidate>0,1,0)) as 有候补量,
        sum(if(candidate=0,1,0)) as 无候补量,
    sum(if(candidate>0 and empty_table>0,1,0)) as 候补空桌量,
    sum(if(candidate>0 and empty_table=0,1,0)) as 候补无空桌量,
    sum(if(candidate=0 and empty_table>0,1,0)) as 无候补空桌量,
    sum(if(candidate=0 and empty_table=0,1,0)) as 无候补无空桌量,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<0,1,0)) as 候补空桌m0档,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(2,0.1*total_table),1,0)) as 候补空桌1档,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(3,0.2*total_table),1,0)) as 候补空桌2档,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(4,0.3*total_table),1,0)) as 候补空桌3档,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<=GREATEST(5,0.5*total_table),1,0)) as 候补空桌4档,
    sum(if(candidate>0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)>GREATEST(5,0.5*total_table),1,0)) as 候补空桌5档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<0,1,0)) as 无候补空桌m0档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(2,0.1*total_table),1,0)) as 无候补空桌1档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(3,0.2*total_table),1,0)) as 无候补空桌2档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<GREATEST(4,0.3*total_table),1,0)) as 无候补空桌3档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)<=GREATEST(5,0.5*total_table),1,0)) as 无候补空桌4档,
    sum(if(candidate=0 and empty_table>0 and (xs_tfl_recommend - xs_tfl)>GREATEST(5,0.5*total_table),1,0)) as 无候补空桌5档,
    sum(if(candidate>0 and empty_table>0,1,0))/sum(if(candidate>0,1,0)) 有候补空桌占有候补比例,
    sum(if(candidate>0 and empty_table=0,1,0))/sum(if(candidate>0,1,0)) 有候补无空桌占有候补比例,
    sum(if(candidate=0 and empty_table>0,1,0))/sum(if(candidate=0,1,0)) 无候补空桌占有无候补比例,
    sum(if(candidate=0 and empty_table=0,1,0))/sum(if(candidate=0,1,0)) 无候补无空桌占无候补比例,

sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) < 0, 1, 0)) as 候补空桌m0档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 1, 1, 0)) as 候补空桌1档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 2, 1, 0)) as 候补空桌2档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 3, 1, 0)) as 候补空桌3档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 4, 1, 0)) as 候补空桌4档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 5, 1, 0)) as 候补空桌5档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 6, 1, 0)) as 候补空桌6档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 7, 1, 0)) as 候补空桌7档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 8, 1, 0)) as 候补空桌8档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 9, 1, 0)) as 候补空桌9档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 10, 1, 0)) as 候补空桌10档绝对值,
sum(if(candidate > 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) > 10, 1, 0)) as 候补空桌11档绝对值,

sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) < 0, 1, 0)) as 无候补空桌m0档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 1, 1, 0)) as 无候补空桌1档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 2, 1, 0)) as 无候补空桌2档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 3, 1, 0)) as 无候补空桌3档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 4, 1, 0)) as 无候补空桌4档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 5, 1, 0)) as 无候补空桌5档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 6, 1, 0)) as 无候补空桌6档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 7, 1, 0)) as 无候补空桌7档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 8, 1, 0)) as 无候补空桌8档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 9, 1, 0)) as 无候补空桌9档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) = 10, 1, 0)) as 无候补空桌10档绝对值,
sum(if(candidate = 0 and empty_table > 0 and (xs_tfl_recommend - xs_tfl) > 10, 1, 0)) as 无候补空桌11档绝对值,

    COUNT(1) as 高低峰数量
from uat.hzy_linshi_toufa_a_end4 a  where xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1
and xs_tfl_recommend>xs_tfl
 GROUP BY IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'); 

 ---
 --- 看下减量是否合理
select IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),sum(if(xs_tfl - xs_tfl_recommend>0,1,0)) as 门店加量数量,
    COUNT(1) as 高低峰数量,COUNT(1) - sum(if(xs_tfl - xs_tfl_recommend>0,1,0)),
    sum(if(xs_tfl - xs_tfl_recommend>0 and xs_tfl_recommend>=b.pre_num,1,0)) as 门店加量但算法投放也够
from uat.hzy_linshi_toufa_a_end4 a 
left join  (select store_name,capacity,time,adb_time,pre_num from alg_prd.dwd_put_in_foundation_di where ds>=20250414 and ds<=20250420) b 
on a.store_name = b.store_name and a.time = b.time and a.abd_time = b.adb_time and a.capacity=b.capacity
 where  a.xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1 GROUP BY IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'); 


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
 WHERE ds >= '20250405' and adb_time =TO_CHAR(DATEADD(TO_DATE(ds,"yyyymmdd"),2,'dd'),"yyyymmdd") and adb_time>=20250414 and adb_time<=20250420
 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店');

--- 差异极端的看看
select *  
from uat.hzy_linshi_toufa_a_end4 a  where xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1
and xs_tfl_recommend>xs_tfl and IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰')='高峰'
and (xs_tfl_recommend - xs_tfl) > 10;

--- 投少的case看看
select a.*,b.pre_num as today_pre_num,c.candidate as last_can,c.candidate_fail as last_fail,c.empty_tab as last_empty
from uat.hzy_linshi_toufa_a_end4 a 
left join  (select store_name,capacity,time,adb_time,pre_num from alg_prd.dwd_put_in_foundation_di where ds>=20250414 and ds<=20250420) b 
on a.store_name = b.store_name and a.time = b.time and a.abd_time = b.adb_time and a.capacity=b.capacity
left join  (select * from alg_prd.dwd_put_in_foundation_di where ds>=20250328 and ds<=20250420) c
on a.store_name = c.store_name and a.time = c.time and a.last_push_day = c.adb_time and a.capacity=c.capacity
 where  a.xs_tfl<=a.total_table and ABS(a.xs_tfl - a.xs_tfl_recommend)>1 and iF(WEEKDAY(TO_DATE(a.abd_time,"yyyymmdd")) >= 4,'高峰','低峰') ='高峰'
 and a.xs_tfl_recommend<a.xs_tfl and a.xs_tfl_recommend<b.pre_num; 



 ---
 select a.*,b.xs_tfl_recommend_new
from (select    store_name,
                abd_time,
                month,
                year,
                day_of_week_name,
                weekofyear,
                is_holiday,
                time,
                capacity,
                cast(total_table as int) as total_table,
                real_tabs_num,
                manager_region_name,
                city_name,
                province_name,
                bus_open_date,
                dc_ftl,
                candidate,
                auto_cancel,
                hand_cancel,
                is_candidate_empty,
                is_candidate_empty_rate,
                bt_table_nue,
                open_table_num,
                ftl,
                effect_table,
                effect_ftl,
                cast(xs_tfl as int) as xs_tfl,
                xs_tfl_recommend,
                dc_table_num,
                user_cancel,
                empty_table,
                if_accept,
                if_reasonable,
                ds
     from alg_prd.ads_monitor_summary_aipush_di where ds>=20250414 and ds<=20250420) a 
left JOIN (select adb_time,
                store_code,
                store_name,
                time,
                capacity,
                xs_tfl,
                limit_tfl,
                tfl_dif,
                daytype,
                nvl(xs_tfl_recommend_new,xs_tfl) as xs_tfl_recommend_new, -- 此处xstfl为推荐的
                last_push_day,
                pre_num,
                nvl(xs_tfl_last,xs_tfl) as xs_tfl_last from  uat.hzy_linshi_toufa_a_end3) b
on a.store_name=b.store_name and a.time=b.time and a.abd_time=b.adb_time and a.capacity=b.capacity
 where a.ds>=20250414 and a.ds<=20250420 and a.store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and a.xs_tfl>a.total_table;

---
select *  from alg_prd.dwd_put_in_foundation_di 
where ds = '${bizdate}' and store_name='北京十七店' and capacity='2~4人桌';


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
 where store_name='北京三十五店' and ds = '20250424' and capacity='2~4人桌';


 ---
 select *  from alg_prd.dwd_put_in_foundation_di 
where ds = '20250419' and store_name='北京三十五店' and capacity='2~4人桌';
-- 
 select *  from alg_prd.dwd_put_in_foundation_di 
where ds = '20250413' and store_name='北京三十五店' and capacity='2~4人桌';


---
SELECT  adb_time
        ,store_code
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250418'
AND     store_name = '北京三十五店'
AND     capacity = '2~4人桌'
;

---
SELECT  adb_time
        ,store_code
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250425'
AND     store_name = '北京三十五店'
AND     capacity = '2~4人桌'
;
 ---
 with base_imf as(
     SELECT 
        a.store_code
        ,max(a.real_tabs_num) as real_tabs_num
        ,max(a.total_table) as total_table
        ,a.capacity
FROM    alg_prd.dwd_put_in_foundation_di a
WHERE   a.ds> '${today800}' and a.ds<='${bizdate}' GROUP BY a.store_code,a.capacity
 )
 select store_code,replace(substr(adb_time,1,10),'-','') as adb_time,real_tabs_num,total_table,capacity from base_imf  
 LATERAL VIEW explode(sequence(TO_DATE('${today}', 'yyyymmdd'),TO_DATE('${today6}', 'yyyymmdd'),INTERVAL  1 DAY)) t as adb_time;
 ---     LATERAL VIEW explode(SEQUENCE(0, 23, 1)) t AS time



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
 where store_name='中山七店' and ds = '20250508' and capacity='2~4人桌' and time>=19;
----



----
SELECT  adb_time
        ,store_code
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,empty_tab
        ,pre_num
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250509'
AND     store_name = '中山七店'
AND     capacity = '2~4人桌' and time>=19
;
---
----
SELECT  adb_time
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,empty_tab
        ,pre_num
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250425'
AND     store_name = '中山七店'
AND     capacity = '2~4人桌' and time>=19
;


--
SELECT  adb_time
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,empty_tab
        ,pre_num
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250509'
AND     store_name = '北京三十五店'
AND     capacity = '2~4人桌' and time>=18
;

----
SELECT  adb_time
        ,store_code
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250429'
AND     store_name = '合肥三店'
AND     capacity = '2~4人桌'
;

---
SELECT  adb_time
        ,store_code
        ,store_name
        ,time
        ,real_tabs_num
        ,capacity
        ,total_table
        ,busi_table_cou
        ,busi_table_rate
        ,xs_tfl
FROM    alg_prd.dwd_put_in_foundation_di
WHERE   ds = '20250422'
AND     store_name = '合肥三店'
AND     capacity = '2~4人桌'
;


----
select store_code,sum(abs(disperse_num_true-disperse_num))/SUM(disperse_num_true) from(
select a.*,b.disperse_num as disperse_num_true from alg_prd.ods_forecast_put_in_foundation_di a
left JOIN alg_prd.dwd_put_in_foundation_di b ON a.forecast_date = b.adb_time and a.store_code = b.store_code and a.time = b.time and a.capacity = b.capacity
 where a.ds>'20250415' and a.ds<'20250427' and b.ds>'20250101' and a.store_code in (SELECT store_code from alg_prd.ads_aggregate_put_in_foundation_di 
            where ds=MAX_PT('alg_prd.ads_aggregate_put_in_foundation_di') GROUP BY store_code)) GROUP BY store_code;

---
select SUM(account_money) from edw_prd.dws_mbr_pos_bill_di where ds>=20250101 and ds<20250501;
select SUM(account_money) from edw_prd.dws_mbr_pos_bill_di where ds>=20240101 and ds<20240501;
select SUM(account_money) from edw_prd.dws_mbr_pos_bill_di where ds>=20230101 and ds<20230501;

---


INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds)
SELECT 
    *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025052214;


---
select *  FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds = 20250426 and store_name='北京三十五店';


 ---
 select  shop_name,category_name,COUNT(1)
from alg_prd.src_algo_material_recommend_cutoff_df 
where ds=MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df') GROUP BY shop_name,category_name;

---
SELECT
  id,
  shop_id,
  shop_name,
  shop_code,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  change_amount,
  old_amount,
  new_amount,
  change_type,
  change_type_name,
  change_time,
  extend_item_id,
  platform,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  dish_info,
  dish_num,
  surplus_available_stock,
  refund_lock_inventory,
  seal_order_lock_inventory,
  dish_id,
  dish_bom_detail_id,
  busi_date,
  bill_no,
  ds
 FROM udi.src_chain_scm_material_change_record_di a
 WHERE ds = '20250518' and not EXISTS (select 1 from  alg_prd_dev.ods_chain_scm_hzy_test b
 WHERE b.ds = '20250518' and  a.id = b.id);
 
 

 ---
 select SUBSTR(change_time,1,13),count(1) from  alg_prd_dev.ods_chain_scm_hzy_test b
 WHERE b.ds = '20250520' GROUP BY SUBSTR(change_time,1,13);




 ---
 select shop_id,store_name,store_code,version from alg_prd.ads_algo_material_recommend_check_df
 where ds=2025052214 and store_name='和派兰州品牌一店' GROUP BY shop_id,store_name,store_code,version;
 
 ---
 select real_inventory,trans_inventory_all_real,future_onthewaynum,is_distribute
  from alg_prd_dev.ads_algo_material_recommend_check_df
 where ds=2025052311 and store_name='东莞五店' and material_code='4000321';
 ---



---
select store_name,material_name,is_distribute,status,recommendnum,version from alg_prd.ads_algo_material_recommend_check_df 
where ds>'2025052300' and store_name='武汉二店' and material_code='3004564';


---
select store_name,material_name,is_distribute,status,recommendnum  from alg_prd.ads_algo_material_recommend_check_df 
where ds='2025052311' and store_name='武汉二店' and material_code='3004565';