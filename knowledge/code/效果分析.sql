-- 
with table1 as 
( select a.store_code,a.store_name,a.capacity,a.time,a.max_tab_num,a.disperse_num,b.disperse_num as forecast_disperse,a.busi_table_cou,a.adb_time 
 from alg_prd.dwd_put_in_foundation_di a  
 left JOIN ( select * from alg_prd.ods_forecast_put_in_foundation_di 
 where ds>=${busi_date_2} and forecast_date=TO_CHAR(DATEADD(TO_DATE(ds,"yyyymmdd"),2,'dd'),"yyyymmdd")) b
 on a.store_code=b.store_code and a.capacity=b.capacity and a.time=b.time and a.adb_time=b.forecast_date
 where a.ds>='${busi_date}' and a.store_name='深圳六十二店')
SELECT
  a.store_name,
  a.abd_time,
  a.is_holiday,
  a.time,
  a.capacity,
  a.total_table,
  a.xs_tfl,
  a.xs_tfl_recommend,
  b.max_tab_num-b.disperse_num as theory_tfl
  ,b.disperse_num
  ,b.busi_table_cou
  ,b.forecast_disperse,
  b.max_tab_num,
  a.empty_table,
  a.candidate,
  a.if_accept,
  a.if_reasonable,
  a.real_tabs_num,
  a.ds
 FROM alg_prd.ads_monitor_summary_aipush_di a
 left JOIN table1 b
 on a.store_name=b.store_name and a.capacity=b.capacity and a.time=b.time and a.abd_time=b.adb_time
 WHERE a.ds >= '${busi_date}' and a.store_name='深圳六十二店' and a.ds>=20250314 ORDER BY abd_time,capacity,cast(time as INT);
 


 --- disperse_num 散客量
 select a.store_code,a.store_name,a.capacity,a.time,a.disperse_num,b.disperse_num as forecast_disperse,a.adb_time 
 from alg_prd.dwd_put_in_foundation_di a  
 left JOIN ( select * from alg_prd.ods_forecast_put_in_foundation_di 
 where ds=TO_CHAR(DATEADD(TO_DATE('${busi_date}',"yyyymmdd"),-2,'dd'),"yyyymmdd") and forecast_date='${busi_date}') b
 on a.store_code=b.store_code and a.capacity=b.capacity and a.time=b.time and a.adb_time=b.forecast_date
 where a.ds='${busi_date}' and a.store_name='深圳六十二店';


 --- 预测的散客值
 select * from alg_prd.ods_forecast_put_in_foundation_di 
 where ds=TO_CHAR(DATEADD(TO_DATE('${busi_date}',"yyyymmdd"),-2,'dd'),"yyyymmdd") and forecast_date='${busi_date}';
---

DROP table if exists uat.ai_push_temporary_0409;
CREATE table uat.ai_push_temporary_0409 as
with table1 as (
select *,weekday(TO_DATE(adb_time,"yyyymmdd")) as day1
from alg_prd.dwd_put_in_foundation_di a where ds>${last4month}
and adb_time not in (SELECT
  date_key
 FROM alg_prd.dim_date where is_holiday=1  -- 剔除节假日
)
)
,
table2 as(
    select *,if(day1>=5,'weekend',if(day1=4,'friday','weekday')) as daytype from table1
),
table3 as (
SELECT *,ROW_NUMBER() OVER (PARTITION BY store_code,capacity,daytype,time ORDER BY adb_time DESC) AS rn FROM table2)
select * from table3 where rn<=5 ;

--- 剔除营销日历表的节假日
SELECT * from uat.ai_push_temporary_0409;
--
select weekday(TO_DATE('20250414',"yyyymmdd"));


--- 
CREATE table uat.ai_order_temporary_0409 as  
select a.* from alg_prd.ads_material_recommend_num_di a
left JOIN (select * FROM  alg_prd.ads_material_recommend_num_di 
        where ds=20250410 and VERSION ='20250410120000') b
        on a.store_code=b.store_code and a.material_code = b.material_code
where a.ds=20250410 and a.VERSION ='20250410110000' and a.status!=b.status
;



---
select * from alg_prd.dwd_strategy_inputdata_merge_di a
left semi join uat.ai_order_temporary_0409 b
on a.material_code = b.material_code and a.pos_store_id = b.shopid
where ds=2025041011 LIMIT 1000;

---
SELECT * from alg_prd.ads_forecast_data_fusion_std_fix_di 
WHERE ds='20250410' and store_code='114692' and material_code='4018112';

--
select * from alg_prd_dev.dwd_forecast_dish_sale_data_di 
where ds=2025040912 and  store_code='114692' and material_code='4018112';
--
SELECT
  date_key
 FROM alg_prd.dim_date where is_holiday=1;



---
drop TABLE uat.ai_order_temporary_0414_a;
create table uat.ai_order_temporary_0414_a as
WITH table1 as(
    select *, if(weekday(TO_DATE(adb_time,"yyyymmdd"))>=5,'weekend',
        if(weekday(TO_DATE(adb_time,"yyyymmdd"))=4,'friday','weekday')) as daytype
         from  alg_prd.dwd_put_in_foundation_di where ds>${last4month} and ds<=${bizdate}
),
table2 as(
    select *,ROW_NUMBER() OVER (PARTITION BY store_code,capacity,daytype,time ORDER BY adb_time DESC) AS rn_time_diff from table1
),
table3 as(
SELECT 
     adb_time,
  store_code,
  store_name,
  time,
  real_tabs_num,
  capacity,
  total_table,
  busi_table_cou,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  xs_tfl,
  daytype,
  pre_num,
  rn1,
  time_decay_factor,
  daytype_decay_factor,
    -- 判断是否需要加量
    CASE 
        WHEN candidate_fail>0 or ((pre_num<0.5*xs_tfl) and(xs_tfl-pre_num>GREATEST(3,total_table * 0.2))) THEN FALSE  -- 候补失败直接不加量
        ELSE (empty_tab >= GREATEST(3, total_table * 0.15))  -- 检查空桌数阈值
    END AS need_increase,
    -- 计算加量值
    CASE 
        WHEN candidate_fail>0 or ((pre_num<0.5*xs_tfl) and(xs_tfl-pre_num>GREATEST(3,total_table * 0.2)))  THEN 0  -- 候补失败加量值为0 或者投放出去也没人定
        WHEN (empty_tab >= GREATEST(3, total_table * 0.15)) THEN 
            GREATEST(  -- 最终结果至少为1
                ROUND(  -- 四舍五入取整
                    LEAST(empty_tab * 0.2, total_table * 0.1)  -- 取20%空桌和10%总桌较小值 -- 担心加多
                ), 
                1  -- 确保四舍五入后最小为1
            )
        ELSE 0  -- 不满足加量条件时加量值为0
    END AS increase_value,

    CASE 
    WHEN candidate_fail>0 or ((pre_num<0.5*xs_tfl) and(xs_tfl-pre_num>GREATEST(3,total_table * 0.2))) THEN 0  -- 候补失败加量值为0
    WHEN (empty_tab >= GREATEST(3, total_table * 0.15)) THEN 
        GREATEST(  -- 最终结果至少为1
            ROUND(  -- 四舍五入取整
                LEAST(empty_tab * 0.2, total_table * 0.1)*time_decay_factor*daytype_decay_factor  -- 取20%空桌和10%总桌较小值 -- 担心加多
            ), 
            1  -- 确保四舍五入后最小为1
        )
    ELSE 0  -- 不满足加量条件时加量值为0
    END AS increase_value_with_factor
FROM 
    (select *,
    ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY cast(busi_table_cou as int) DESC) AS rn1,
    if(ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY cast(busi_table_cou as int) DESC)<=2,0.8,
        if(ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY cast(busi_table_cou as int) DESC)<=4,0.9,1)) as time_decay_factor,
    if(weekday(TO_DATE(adb_time,"yyyymmdd"))>=5,0.8,
        if(weekday(TO_DATE(adb_time,"yyyymmdd"))=4,0.9,1)) as daytype_decay_factor
     from table2 where rn_time_diff<=1))
select *,LEAST(xs_tfl + increase_value_with_factor,total_table) as xs_tfl_recommend_new from table3;


---- 
select  
    *
from uat.ai_order_temporary_0414_a 
where store_name='长沙一店';
--

--

 SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds=2025041611
        and store_code
        in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df')   ) 
        and  pos_store_id='4951E443C4C64452000163E32A49206F' and material_code='1701184' limit 10000;

--
