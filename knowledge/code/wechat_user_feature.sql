select * from uat.ai_markting_auto_linshi1 where ds='20251113';


---
drop table if EXISTS uat.ai_markting_auto_linshi1_3;
CREATE table if not exists  uat.ai_markting_auto_linshi1_3 as 
with table1 as (
    select *,REPLACE(send_time,'-','') as s1  from uat.ai_markting_auto_linshi1 where ds='20251113'
)
select a.mbr_id as a1,b.mbr_id,send_time,
  strategy_name,
  channel,
  group_name,
  crowd_package_id,
  activity_id,
  coupon_id,
  store_reason
 from udi.ods_cdp_segmentations_detail_di_new a 
 left join cmdm.dim_mbr_private_basic b on a.mbr_id=b.unionid and b.ds = MAX_PT('cmdm.dim_mbr_private_basic')
 INNER JOIN table1 c on a.id=c.crowd_package_id and a.ds = c.s1
;

--
--  SELECT * from cmdm.dim_mbr_private_basic b where b.ds = MAX_PT('cmdm.dim_mbr_private_basic');
select coupon_id from uat.ai_markting_auto_linshi1_3 GROUP BY coupon_id;


---
select strategy_name,crowd_package_id,group_name,coupon_id,count(1) 
from uat.ai_markting_auto_linshi1_3 GROUP BY strategy_name,crowd_package_id,group_name,coupon_id;

--- 
SELECT 
    strategy_name,
    crowd_package_id,
    group_name,
    coupon_id,
    mbr_id,
    send_time,
    RANK() OVER (
        PARTITION BY strategy_name, crowd_package_id, group_name, coupon_id 
        ORDER BY RAND()
    ) AS rank_num
FROM uat.ai_markting_auto_linshi1_3;
--
-- 方法1：使用窗口函数进行采样（推荐）
drop table if exists uat.ai_markting_auto_linshi1_4;
CREATE table if not exists  uat.ai_markting_auto_linshi1_4 as 
WITH ranked_data AS (
  SELECT 
    a1,
    mbr_id,
    send_time,
    strategy_name,
    channel,
    group_name,
    crowd_package_id,
    activity_id,
    coupon_id,
    store_reason,
    -- 为每个活动+组别内的记录生成随机序号
    ROW_NUMBER() OVER (
      PARTITION BY strategy_name, group_name 
      ORDER BY RAND()
    ) as rn,
    -- 计算每个活动+组别的总记录数
    COUNT(*) OVER (
      PARTITION BY strategy_name, group_name
    ) as group_count
  FROM uat.ai_markting_auto_linshi1_3
  WHERE group_name IS NOT NULL  -- 确保组别不为空
),
min_counts AS (
  SELECT 
    strategy_name,
    -- 找到每个活动中实验组和对照组的最小数量
    MIN(group_count) as min_count
  FROM ranked_data
  GROUP BY strategy_name
  HAVING MIN(group_count) > 0  -- 确保有数据可采样
)
SELECT 
  a1,
  mbr_id,
  REPLACE(send_time,'-','') as send_time,
  rd.strategy_name,
  channel,
  group_name,
  crowd_package_id,
  activity_id,
  coupon_id,
  store_reason
FROM ranked_data rd
JOIN min_counts mc ON rd.strategy_name = mc.strategy_name
WHERE rd.rn <= mc.min_count
ORDER BY strategy_name, group_name;



----
SELECT a.*
from uat.ai_markting_auto_linshi1_4 a;


--
Drop table if  EXISTS uat.ai_markting_auto_linshi1_5;
CREATE table if not EXISTS uat.ai_markting_auto_linshi1_5 AS 
WITH  table1 as (
    select coupon_type,benefit_name,coupon_name,template_id
 from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20251111  GROUP BY 
coupon_type,benefit_name,coupon_name,template_id
)
SELECT  
    nvl(a.mbr_id,a.a1) as mbr_id
    ,send_time,
  strategy_name,
  channel,
  group_name,
  crowd_package_id,
  activity_id,
  coupon_id,
  store_reason,
  use_date,coupon_type,benefit_name,coupon_name,IF(c.mbr_id is not NULL ,1,0) as LABEL 
from (select *,replace(SUBSTR(DATEADD(TO_DATE(send_time,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date
     from uat.ai_markting_auto_linshi1_4) a
left join table1 b on a.coupon_id = b.template_id
 left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250901) c
    on  nvl(a.mbr_id,a.a1) = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.send_time,'yyyymmdd') -- 发券日开始 看得分区日期
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.send_time,'yyyymmdd'),6,'dd');



-- 出单率
SELECT strategy_name,group_name,SUM(LABEL)/COUNT(1) as cdl,COUNT(1) as cnt
from uat.ai_markting_auto_linshi1_5
GROUP BY strategy_name,group_name;


---
select * from uat.ai_markting_auto_linshi1_5 ;
----
DROP table if EXISTS uat.ai_sale_user_id_1114_train_qw;
create table uat.ai_sale_user_id_1114_train_qw as 
WITH table1 as (
    select * from uat.ai_markting_auto_linshi1_5 
)

,id1 as (
    select  use_date from table1
    GROUP BY use_date)
SELECT a.mbr_id,        
                            case 
                                when c.mbr_level_name = '红海' then 1
                                when c.mbr_level_name = '银海' THEN  2
                                when c.mbr_level_name = '金海' THEN  3
                                when c.mbr_level_name = '黑海' THEN  4
                                else 5
                                END as mbr_level_name
    ,c.avg_money,c.avg_reduce_money, 
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if(if_silent='是',1,0) as if_silent,
  if(if_lower_price='是',1,0) as if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if(if_awaken='是',1,0) as if_awaken,
  reduce_money_book_pro,
  if(if_silent_1='是',1,0) as if_silent_1,
  if(if_silent_2='是',1,0) as if_silent_2,
    d.last_expense_time,
  d.last_m,
  d.last_q,
  d.last_dw,
  d.last_wk,
  d.df_last_expense_time,
  d.city_name,
  d.province_name,
  d.most_fre_m,
  d.m_ar_times,
  d.most_freq_q,
  d.q_ar_times,
  d.most_freq_w,
  d.w_ar_times,
  d.avg_discount,
  d.avg_person,
  d.median_person,
  d.min_account,
  d.max_account,
  d.median_account,
  d.min_reduce,
  d.max_reduce,
  d.median_reduce,
  d.avg_discount_2,
  d.avg_per_discount_2,
  d.avg_per_account_2,
  d.usually_city,
  d.usually_city_times,
  d.is_qw,
  a.send_time,
  a.coupon_type,
  a.treatment,
  a.label,
  one_month_consume_times,
  one_month_avg_account,
  one_m_avg_discount,
  three_month_consume_times,
  three_month_avg_account,
  three_m_avg_discount,
  six_month_consume_times,
  six_month_avg_account,
  six_m_avg_discount,
  one_year_consume_times,
  one_year_avg_account,
  one_year_avg_discount,
  two_year_consume_times,
  two_y_avg_account,
  two_y_avg_discount,
  three_year_consume_times,
  three_year_avg_account,
  three_year_avg_discount
   from (select *,if(group_name='实验组',1,0) as treatment from uat.ai_markting_auto_linshi1_5)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
left join alg_prd.dwd_mbr_marketing_model_feature_v2_1 e on a.mbr_id = e.mbr_id and e.ds = a.use_date and e.ds in (select use_date from id1)

;
---
select COUNT(1) from uat.ai_sale_user_id_1114_train_qw;
--- 去掉编码 

drop table if EXISTS uat.ai_sale_user_id_1114_train_qw_a;
create table uat.ai_sale_user_id_1114_train_qw_a as 
with city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20251015' GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20251015' and pro_id is not null GROUP BY province_name
)
,coupon_imf as (
    select benefit_name, 
        CASE
        when benefit_name = '菜品79折优惠券' THEN 7.9
        WHEN benefit_name = '菜品85折优惠券' THEN 8.5
        WHEN  benefit_name = '32元代金券(满260元可用)' THEN 8.9
        ELSE NULL
    END AS 折扣,
    CASE 
        WHEN benefit_name = '32元代金券(满260元可用)' then 32
        when benefit_name like "%折%" then 100
        ELSE 0
    END AS 最高减免金额,
    IF(benefit_name='',NULL, if(benefit_name like "%菜品%",1,0)) 是否菜品券
from uat.ai_markting_auto_linshi1_5
group by benefit_name
),
mbr_imf as(
    select a.benefit_name,mbr_id,a.send_time,if(a.group_name='实验组',1,0) as treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_markting_auto_linshi1_5 a
    left join coupon_imf b on a.benefit_name = b.benefit_name
)
SELECT
  a.mbr_id,
  mbr_level_name,
  avg_money,
  avg_reduce_money,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  most_fre_m,
  m_ar_times,
  most_freq_q,
  q_ar_times,
  most_freq_w,
  w_ar_times,
  avg_discount,
  avg_person,
  median_person,
  min_account,
  max_account,
  median_account,
  min_reduce,
  max_reduce,
  median_reduce,
  avg_discount_2,
  avg_per_discount_2,
  avg_per_account_2,
  usually_city_times,
  is_qw,
  a.send_time,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id as area_city_id_init
  ,c.area_city_id as area_city_id_usually,
  d.pro_id,
  e1.折扣 as coupon_discount,
  e1.最高减免金额 as coupon_max_reduce,
  e1.是否菜品券 as is_dish_coupon,
    one_month_consume_times,
  one_month_avg_account,
  one_m_avg_discount,
  three_month_consume_times,
  three_month_avg_account,
  three_m_avg_discount,
  six_month_consume_times,
  six_month_avg_account,
  six_m_avg_discount,
  one_year_consume_times,
  one_year_avg_account,
  one_year_avg_discount,
  two_year_consume_times,
  two_y_avg_account,
  two_y_avg_discount,
  three_year_consume_times,
  three_year_avg_account,
  three_year_avg_discount
 FROM uat.ai_sale_user_id_1114_train_qw a
left join city b on a.city_name = b.city_name
left join city c on a.usually_city = c.city_name
left join pro d on a.province_name = d.province_name
left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time = e1.send_time and a.label = e1.label and a.treatment = e1.treatment
GROUP BY 
a.mbr_id,
  mbr_level_name,
  avg_money,
  avg_reduce_money,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  most_fre_m,
  m_ar_times,
  most_freq_q,
  q_ar_times,
  most_freq_w,
  w_ar_times,
  avg_discount,
  avg_person,
  median_person,
  min_account,
  max_account,
  median_account,
  min_reduce,
  max_reduce,
  median_reduce,
  avg_discount_2,
  avg_per_discount_2,
  avg_per_account_2,
  usually_city_times,
  is_qw,
  a.send_time,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id 
  ,c.area_city_id 
  ,d.pro_id,
  e1.折扣 
  ,e1.最高减免金额 ,
  e1.是否菜品券,
    one_month_consume_times,
  one_month_avg_account,
  one_m_avg_discount,
  three_month_consume_times,
  three_month_avg_account,
  three_m_avg_discount,
  six_month_consume_times,
  six_month_avg_account,
  six_m_avg_discount,
  one_year_consume_times,
  one_year_avg_account,
  one_year_avg_discount,
  two_year_consume_times,
  two_y_avg_account,
  two_y_avg_discount,
  three_year_consume_times,
  three_year_avg_account,
  three_year_avg_discount
;


---
select COUNT(1) from uat.ai_sale_user_id_1114_train_qw_a;
select treatment,COUNT(1) from uat.ai_sale_user_id_1114_train_qw_a GROUP BY treatment;


---
select treatment,SUM(label)/COUNT(1),COUNT(1) from uat.ai_sale_user_id_1114_train_qw_a GROUP BY treatment;



--- 
SELECT treatment,coupon_type,coupon_max_reduce,coupon_discount from uat.ai_sale_user_id_1114_train_qw_a 
GROUP BY treatment,coupon_type,coupon_max_reduce,coupon_discount;


--
select coupon_type,benefit_name,coupon_name,template_id
 from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20251111 and  template_id in (SELECT coupon_id from uat.ai_markting_auto_linshi1_4 GROUP BY coupon_id)
GROUP BY 
coupon_type,benefit_name,coupon_name,template_id; 

