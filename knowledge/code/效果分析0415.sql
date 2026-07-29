---- before optimize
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
 WHERE ds >= '20250405' and adb_time =TO_CHAR(DATEADD(TO_DATE(ds,"yyyymmdd"),2,'dd'),"yyyymmdd") and adb_time>=20250407 and adb_time<=20250413
 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店');

---- before optimize
select sum(if(ABS(xs_tfl - xs_tfl_recommend)<=1,1,0))/COUNT(1) as 采纳率,COUNT(1) as 数量
from alg_prd.ads_monitor_summary_aipush_di a  where a.ds>=20250407 and a.ds<=20250413 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and xs_tfl<=total_table;
---


-- 不采纳的里面  有无候补的比例
select IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),sum(if(candidate>0,1,0))/COUNT(1) 候补占比,1-sum(if(candidate>0,1,0))/COUNT(1) 不候补占比
from alg_prd.ads_monitor_summary_aipush_di a  where a.ds>=20250407 and a.ds<=20250413 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1 GROUP BY IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'); 

-- 不采纳的里面  有无候补中 有无空桌的比例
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
from alg_prd.ads_monitor_summary_aipush_di a  where a.ds>=20250407 and a.ds<=20250413 and store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1 and xs_tfl_recommend>xs_tfl
GROUP BY IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'); 

--- 看下减量是否合理
select IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),sum(if(xs_tfl - xs_tfl_recommend>0,1,0)) as 门店加量数量,
    COUNT(1) as 高低峰数量,COUNT(1) - sum(if(xs_tfl - xs_tfl_recommend>0,1,0)),
    sum(if(xs_tfl - xs_tfl_recommend>0 and xs_tfl_recommend>=b.pre_num,1,0)) as 门店加量但算法投放也够
from alg_prd.ads_monitor_summary_aipush_di a 
left join  (select store_name,capacity,time,adb_time,pre_num from alg_prd.dwd_put_in_foundation_di where ds>=20250407 and ds<=20250413) b 
on a.store_name = b.store_name and a.time = b.time and a.abd_time = b.adb_time and a.capacity=b.capacity
 where a.ds>=20250407 and a.ds<=20250413 and a.store_name in ('北京二十四店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店') and a.xs_tfl<=total_table and ABS(xs_tfl - xs_tfl_recommend)>1 GROUP BY IF(WEEKDAY(TO_DATE(abd_time,"yyyymmdd")) >= 4,'高峰','低峰'); 




--  after optimize
select IF(WEEKDAY(TO_DATE(a.abd_time,"yyyymmdd")) >= 4,'高峰','低峰'),sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0))/COUNT(1) as 采纳率,COUNT(1) as 数量,
sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0)) as 采纳数,
COUNT(1) - sum(if(ABS(a.xs_tfl - b.xs_tfl_recommend_new)<=1,1,0)) as 不采纳数
from alg_prd.ads_monitor_summary_aipush_di a 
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
 where a.ds>=20250407 and a.ds<=20250413 and a.store_name in ('北京二十四店',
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
 select a.store_name,a.abd_time,a.time,a.capacity,a.xs_tfl_recommend as init,b.xs_tfl_recommend_new as xs_tfl_recommend,a.xs_tfl,a.candidate,a.empty_table,
 a.total_table,b.xs_tfl_last,b.pre_num,b.last_push_day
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
 where a.ds>=20250407 and a.ds<=20250413 and a.store_name in ('北京二十四店',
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
left join  (select store_name,capacity,time,adb_time,pre_num from alg_prd.dwd_put_in_foundation_di where ds>=20250407 and ds<=20250413) b 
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
 WHERE ds >= '20250405' and adb_time =TO_CHAR(DATEADD(TO_DATE(ds,"yyyymmdd"),2,'dd'),"yyyymmdd") and adb_time>=20250407 and adb_time<=20250413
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
left join  (select store_name,capacity,time,adb_time,pre_num from alg_prd.dwd_put_in_foundation_di where ds>=20250407 and ds<=20250413) b 
on a.store_name = b.store_name and a.time = b.time and a.abd_time = b.adb_time and a.capacity=b.capacity
left join  (select * from alg_prd.dwd_put_in_foundation_di where ds>=20250328 and ds<=20250420) c
on a.store_name = c.store_name and a.time = c.time and a.last_push_day = c.adb_time and a.capacity=c.capacity
 where  a.xs_tfl<=a.total_table and ABS(a.xs_tfl - a.xs_tfl_recommend)>1 and iF(WEEKDAY(TO_DATE(a.abd_time,"yyyymmdd")) >= 4,'高峰','低峰') ='高峰'
 and a.xs_tfl_recommend<a.xs_tfl and a.xs_tfl_recommend<b.pre_num; 

---
---
select * from  edw_prd.dwd_pub_tydc_table_launch_di
        WHERE ds =20250328  and store_name='北京三十五店';

---


--- ads_put_in_learn_store_recommend_di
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
 WHERE ds = '20250417';

--- 
SELECT * from alg_prd.dwd_put_in_foundation_di 
where ds=20250411 and capacity='2~4人桌' and store_name='合肥三店';


---
SELECT st.store_code
      ,st.store_name
      ,a.*
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
LEFT JOIN   (SELECT  order_id
                    ,position
            FROM    udi.src_tydc_order_table_df
            WHERE   ds > '${bizdate_30}'
            GROUP BY order_id
                    ,position
            ) b
ON      a.order_id = b.order_id
LEFT JOIN edw_prd.dwd_trd_pos_bill_di AS bill
  ON bill.store_code = st.store_code 
  AND bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND a.customer_key = bill.mbr_id
  AND REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ','') >= TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),-1,'hh'),'yyyymmddhh')
  AND REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ','') <= TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),1,'hh'),'yyyymmddhh')
  AND REPLACE(SUBSTR(bill.open_time,1,10),'-','') >= '${bizdate}'
  AND REPLACE(SUBSTR(bill.bill_time,1,10),'-','') <= '${today}'
WHERE a.ds = '${bizdate}'
  AND status <> '7' --剃掉无效数据
  AND order_type = '1'
  --AND st.store_name = '天津六店'
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
  and st.store_name='合肥三店';

  ----
  