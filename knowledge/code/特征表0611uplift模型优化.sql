--- 版本说明
--- ai_sale_user_id_0317_all_consume_feature_1_E  优化样本组成，不区分正负样本采样
--- ai_sale_user_id_0317_all_consume_feature_1_C   区分正负样本采样，但是让对照组样本大于实验组样本，最终的影响是 在实际建模中，样本数量变多。
--- ai_sale_user_id_0317_all_consume_feature_1_B 
 

-- DROP table if exists uat.ai_sale_experiment_contrast_union_end0611_all_new;
-- create table uat.ai_sale_experiment_contrast_union_end0611_all_new AS
-- select * from uat.ai_sale_experiment_0314 where (label=1) or(label=0 and RAND()<0.1)
-- UNION 
-- select * from uat.ai_sale_contrast_0314 where (label=1) or(label=0 and RAND()<0.5);


-- ---
-- select treatment,COUNT(1) from uat.ai_sale_experiment_contrast_union_end0611_all_new GROUP BY treatment;


-- ---
-- select treatment,label,COUNT(1) 
-- from uat.ai_sale_experiment_contrast_union_end0611_all_new GROUP BY treatment,label;


-- ----
-- DROP table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature;
-- create table uat.ai_sale_user_id_0317_all_consume_feature as 
-- WITH id1 as (
--     select replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0611_all_new 
--     GROUP BY replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-',''))
-- SELECT a.mbr_id,        
--                             case 
--                                 when c.mbr_level_name = '红海' then 1
--                                 when c.mbr_level_name = '银海' THEN  2
--                                 when c.mbr_level_name = '金海' THEN  3
--                                 when c.mbr_level_name = '黑海' THEN  4
--                                 else 5
--                                 END as mbr_level_name
--     ,c.avg_money,c.avg_reduce_money, 
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if(if_silent='是',1,0) as if_silent,
--   if(if_lower_price='是',1,0) as if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if(if_awaken='是',1,0) as if_awaken,
--   reduce_money_book_pro,
--   if(if_silent_1='是',1,0) as if_silent_1,
--   if(if_silent_2='是',1,0) as if_silent_2,
--     d.last_expense_time,
--   d.last_m,
--   d.last_q,
--   d.last_dw,
--   d.last_wk,
--   d.df_last_expense_time,
--   d.city_name,
--   d.province_name,
--   d.most_fre_m,
--   d.m_ar_times,
--   d.most_freq_q,
--   d.q_ar_times,
--   d.most_freq_w,
--   d.w_ar_times,
--   d.avg_discount,
--   d.avg_person,
--   d.median_person,
--   d.min_account,
--   d.max_account,
--   d.median_account,
--   d.min_reduce,
--   d.max_reduce,
--   d.median_reduce,
--   d.avg_discount_2,
--   d.avg_per_discount_2,
--   d.avg_per_account_2,
--   d.usually_city,
--   d.usually_city_times,
--   d.is_qw,
--   a.send_time_day,
--   a.coupon_type,
--   a.treatment,
--   a.label
--    from (select *,replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0611_all_new)  a
-- left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_stu IS NULL AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
-- where a.coupon_type is not null

-- ;

-- --- 去掉编码 

-- drop table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature_1_C;
-- create table uat.ai_sale_user_id_0317_all_consume_feature_1_C as 
-- with city as(
--     SELECT
--   city_name,max(area_city_id) as area_city_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' GROUP BY city_name
-- ),
-- pro as (
--     SELECT
--   province_name,max(pro_id) as pro_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
-- )
-- ,coupon_imf as (
--     select benefit_name, 
--         CASE
--         when benefit_name = '8折优惠券(最高立减30元)' THEN 8
--         WHEN benefit_name = '8折优惠券(最高立减35元)' THEN 8
--         WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减40元)' THEN 8
--         WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减30元)' THEN 8
--         WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减35元)' THEN 8

--         WHEN INSTR(benefit_name, '折') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '折') - 2, 2) AS DOUBLE) / 10
--         ELSE NULL
--     END AS 折扣,
--     CASE 
--         WHEN INSTR(benefit_name, '最高立减') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '最高立减') + 4, INSTR(benefit_name, '元') - INSTR(benefit_name, '最高立减') - 4) AS INT)
--         ELSE NULL
--     END AS 最高减免金额,
--     IF(benefit_name='',NULL, if(benefit_name like "%菜品%",1,0)) 是否菜品券
-- from uat.ai_sale_experiment_contrast_union_end0611_all_new
-- group by benefit_name
-- ),
-- mbr_imf as(
--     select a.benefit_name,mbr_id,a.send_time_day,a.treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_sale_experiment_contrast_union_end0611_all_new a
--     left join coupon_imf b on a.benefit_name = b.benefit_name
-- )
-- SELECT
--   a.mbr_id,
--   mbr_level_name,
--   avg_money,
--   avg_reduce_money,
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if_silent,
--   if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if_awaken,
--   reduce_money_book_pro,
--   if_silent_1,
--   if_silent_2,
--   last_m,
--   last_q,
--   last_dw,
--   last_wk,
--   df_last_expense_time,
--   most_fre_m,
--   m_ar_times,
--   most_freq_q,
--   q_ar_times,
--   most_freq_w,
--   w_ar_times,
--   avg_discount,
--   avg_person,
--   median_person,
--   min_account,
--   max_account,
--   median_account,
--   min_reduce,
--   max_reduce,
--   median_reduce,
--   avg_discount_2,
--   avg_per_discount_2,
--   avg_per_account_2,
--   usually_city_times,
--   is_qw,
--   a.send_time_day,
--   coupon_type,
--   a.treatment,
--   a.label,
--   b.area_city_id as area_city_id_init
--   ,c.area_city_id as area_city_id_usually,
--   d.pro_id,
--   e1.折扣 as coupon_discount,
--   e1.最高减免金额 as coupon_max_reduce,
--   e1.是否菜品券 as is_dish_coupon
--  FROM uat.ai_sale_user_id_0317_all_consume_feature a
-- left join city b on a.city_name = b.city_name
-- left join city c on a.usually_city = c.city_name
-- left join pro d on a.province_name = d.province_name
-- left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time_day = e1.send_time_day and a.label = e1.label and a.treatment = e1.treatment
-- where a.coupon_type is not null
-- GROUP BY 
-- a.mbr_id,
--   mbr_level_name,
--   avg_money,
--   avg_reduce_money,
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if_silent,
--   if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if_awaken,
--   reduce_money_book_pro,
--   if_silent_1,
--   if_silent_2,
--   last_m,
--   last_q,
--   last_dw,
--   last_wk,
--   df_last_expense_time,
--   most_fre_m,
--   m_ar_times,
--   most_freq_q,
--   q_ar_times,
--   most_freq_w,
--   w_ar_times,
--   avg_discount,
--   avg_person,
--   median_person,
--   min_account,
--   max_account,
--   median_account,
--   min_reduce,
--   max_reduce,
--   median_reduce,
--   avg_discount_2,
--   avg_per_discount_2,
--   avg_per_account_2,
--   usually_city_times,
--   is_qw,
--   a.send_time_day,
--   coupon_type,
--   a.treatment,
--   a.label,
--   b.area_city_id 
--   ,c.area_city_id 
--   ,d.pro_id,
--   e1.折扣 
--   ,e1.最高减免金额 ,
--   e1.是否菜品券 
-- ;


-- ---- 统计下数量
-- select treatment,COUNT(1)
-- from  uat.ai_sale_user_id_0317_all_consume_feature_1_C
-- GROUP BY treatment;


----


DROP table if exists uat.ai_sale_experiment_contrast_union_end0611_all_new;
create table uat.ai_sale_experiment_contrast_union_end0611_all_new AS
select * from uat.ai_sale_experiment_0314 where RAND()<0.3
UNION 
select * from uat.ai_sale_contrast_0314;

---

---
select label,COUNT(1) from uat.ai_sale_experiment_0314 GROUP BY label;
select label,COUNT(1) from uat.ai_sale_contrast_0314 GROUP BY label;


---
select treatment,label,COUNT(1) 
from uat.ai_sale_experiment_contrast_union_end0611_all_new GROUP BY treatment,label;


----
DROP table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature;
create table uat.ai_sale_user_id_0317_all_consume_feature as 
WITH id1 as (
    select replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0611_all_new 
    GROUP BY replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-',''))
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
  a.send_time_day,
  a.coupon_type,
  a.treatment,
  a.label
   from (select *,replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0611_all_new)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_stu IS NULL AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
where a.coupon_type is not null

;

--- 去掉编码 

drop table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature_1_E;
create table uat.ai_sale_user_id_0317_all_consume_feature_1_E as 
with city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
)
,coupon_imf as (
    select benefit_name, 
        CASE
        when benefit_name = '8折优惠券(最高立减30元)' THEN 8
        WHEN benefit_name = '8折优惠券(最高立减35元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减40元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减30元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减35元)' THEN 8

        WHEN INSTR(benefit_name, '折') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '折') - 2, 2) AS DOUBLE) / 10
        ELSE NULL
    END AS 折扣,
    CASE 
        WHEN INSTR(benefit_name, '最高立减') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '最高立减') + 4, INSTR(benefit_name, '元') - INSTR(benefit_name, '最高立减') - 4) AS INT)
        ELSE NULL
    END AS 最高减免金额,
    IF(benefit_name='',NULL, if(benefit_name like "%菜品%",1,0)) 是否菜品券
from uat.ai_sale_experiment_contrast_union_end0611_all_new
group by benefit_name
),
mbr_imf as(
    select a.benefit_name,mbr_id,a.send_time_day,a.treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_sale_experiment_contrast_union_end0611_all_new a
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
  a.send_time_day,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id as area_city_id_init
  ,c.area_city_id as area_city_id_usually,
  d.pro_id,
  e1.折扣 as coupon_discount,
  e1.最高减免金额 as coupon_max_reduce,
  e1.是否菜品券 as is_dish_coupon
 FROM uat.ai_sale_user_id_0317_all_consume_feature a
left join city b on a.city_name = b.city_name
left join city c on a.usually_city = c.city_name
left join pro d on a.province_name = d.province_name
left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time_day = e1.send_time_day and a.label = e1.label and a.treatment = e1.treatment
where a.coupon_type is not null and send_time_day is not NULL 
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
  a.send_time_day,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id 
  ,c.area_city_id 
  ,d.pro_id,
  e1.折扣 
  ,e1.最高减免金额 ,
  e1.是否菜品券 
;


---- 统计下数量
select send_time_day,COUNT(1)
from  uat.ai_sale_user_id_0317_all_consume_feature_1_E
GROUP BY send_time_day;
---