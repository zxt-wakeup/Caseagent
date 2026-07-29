--odps sql 
--********************************************************************--
--创建时间:2025-03-26 10:24:03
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
select * from uat.ai_sale_valid_group_1011;

-- 对照组
select COUNT(1) from udi.ods_cdp_segmentations_detail_di_new
 where ds=20250311 and id='1011190';
--
-- 对照组
select COUNT(1)
 from udi.ods_cdp_segmentations_detail_di_new
 where ds=20250905 and id='1014511';
--
select * from  edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20251001 AND remark like "%订座挽回%" and template_id='h728622754002620416'
and replace(SUBSTR(send_time,1,10),'-','')=20250905;
---
select send_time from uat.ai_sale_valid_group_1011 GROUP BY send_time;
--- 
drop table if exists uat.ai_sale_valid_group_1011;
CREATE TABLE IF NOT EXISTS uat.ai_sale_valid_group_1011 as
select  a.mbr_id,a.coupon_type,a.benefit_name,a.send_time,treatment,max(c.open_time) as max_open_time from (
select mbr_id,coupon_type,benefit_name,replace(SUBSTR(send_time,1,10),'-','') as send_time,1 as treatment
from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20251001 and replace(SUBSTR(send_time,1,10),'-','')=20250905 and activity_parent_type='精准投放' 
and template_id='h728622754002620416' AND remark like "%订座挽回%"
 UNION 
 select mbr_id,'' as conpon_type,'' as benefit_name,'20250905' as send_time,0 as treatment from udi.ods_cdp_segmentations_detail_di_new
 where ds=20250905 and id='1014511'  
   ) a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250201) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.send_time,'yyyymmdd') -- 发券日开始 看得分区日期
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.send_time,'yyyymmdd'),6,'dd')
    GROUP BY  a.mbr_id,a.coupon_type,a.benefit_name,a.send_time,a.treatment;

---
select benefit_name,COUNT(1) 
from uat.ai_sale_valid_group_1011 GROUP BY benefit_name;
---
select treatment,coupon_type,COUNT(1) 
from  uat.ai_sale_valid_group_1011 GROUP BY treatment,coupon_type;
---
DROP table if EXISTS uat.ai_sale_valid_group_1011_b;
CREATE table if not exists uat.ai_sale_valid_group_1011_b as 
select  mbr_id,
  coupon_type,
  benefit_name,
  send_time as send_time_day,
  max_open_time,
  treatment,
  if(max_open_time is not null,1,0) as label
from uat.ai_sale_valid_group_1011;
---
select treatment,coupon_type,label,COUNT(1) 
from  uat.ai_sale_valid_group_1011_b GROUP BY treatment,coupon_type,label;
---
DROP table if EXISTS uat.ai_sale_user_id_1011_valid_feature;
create table uat.ai_sale_user_id_1011_valid_feature as 
WITH table1 as (
    select * from uat.ai_sale_valid_group_1011_b 
)

,id1 as (
    select replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from table1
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
   from (select *,replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_valid_group_1011_b)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_stu IS NULL AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
left join alg_prd.dwd_mbr_marketing_model_feature_v2_1 e on a.mbr_id = e.mbr_id and e.ds = a.use_date and e.ds in (select use_date from id1)
where a.coupon_type is not null

;

--- 去掉编码 

drop table if EXISTS uat.ai_sale_user_id_1011_valued_1_A;
create table uat.ai_sale_user_id_1011_valued_1_A as 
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
from uat.ai_sale_valid_group_1011_b
group by benefit_name
),
mbr_imf as(
    select a.benefit_name,mbr_id,a.send_time_day,a.treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_sale_valid_group_1011_b a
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
 FROM uat.ai_sale_user_id_1011_valid_feature a
left join city b on a.city_name = b.city_name
left join city c on a.usually_city = c.city_name
left join pro d on a.province_name = d.province_name
left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time_day = e1.send_time_day and a.label = e1.label and a.treatment = e1.treatment
where a.coupon_type is not null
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
----

---
select * from uat.ai_sale_user_id_1011_valued_1_A;
--
SELECT *,'20250905' as send_time_day from alg_prd.dwd_mbr_marketing_model_feature_v2_1
where ds= '20250904';
-- ----
-- select treatment,coupon_discount,coupon_type,coupon_max_reduce,COUNT(1) 
-- from uat.ai_sale_user_id_1011_valued_1_A 
-- GROUP BY treatment,coupon_discount,coupon_type,coupon_max_reduce;

-- ---
-- SELECT LOWER('LoweR');

-- --
-- SELECT * from uat.ai_sale_valid_group_1011_b;



-- --
-- CREATE table if not exists uat.ai_sale_user_id_1011_valued_1_A_b as 
-- SELECT a.*,b.benefit_name from uat.ai_sale_user_id_1011_valued_1_A a
-- left join uat.ai_sale_valid_group_1011_b b on a.mbr_id=b.mbr_id;

-- --- 
-- drop table uat.ai_sale_evaluate_table1;
-- CREATE TABLE IF NOT EXISTS uat.ai_sale_evaluate_table1(
-- 	mbr_id STRING COMMENT '会员唯一标识',
--     init_name STRING COMMENT '会员初始名称',
--     benefit_name STRING COMMENT '福利名称',
--     uplift FLOAT COMMENT '提升情况',
--     group STRING COMMENT '会员组别') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true') 
-- LIFECYCLE 3;



-- ---
-- select bom,COUNT(1) from alg_prd.dwd_strategy_inputdata_merge_di 
-- where ds=2025052911 GROUP BY bom;

-- --
-- SELECT * from uat.ai_sale_evaluate_table1;



-- --
-- SELECT bom from alg_prd.dwd_strategy_inputdata_sealstock_normal_remake 
-- WHERE ds=2025052911 GROUP BY bom;

-- ---
-- SELECT * from ;

-- --
-- select COUNT(1) from udi.ods_cdp_segmentations_detail_di_new
--  where ds=20250919 and id='1017483';

-- --
-- select COUNT(1) from udi.ods_cdp_segmentations_detail_di_new
--  where ds=20250919 and id='1017491';

--  --
--  select * from edw_prd.dws_mbr_pos_bill_di where ds>=20250919 and ds<=20250925;
--
SELECT  *
FROM    alg_prd.dwd_strategy_inputdata_merge_di
WHERE   ds = 2025102314
AND     shop_name = '长沙八店'
AND     (
            material_code = '4036093'
            OR      material_code = '4000843'
)
;