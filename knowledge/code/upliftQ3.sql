--odps sql 
--********************************************************************--
--创建时间:2025-11-19 10:43:26
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--- 手动输入id 券id
---- 
SET odps.sql.type.system.odps2 = true;
drop table if EXISTS  uat.ai_sale_uplift_remodelai;
CREATE TABLE uat.ai_sale_uplift_remodelai as 
    SELECT 
        a.id,
        COALESCE(b.mbr_id, a.mbr_id) AS mbr_id,  -- 优先取关联后的mbr_id
        a.ds
    FROM (
        SELECT 
            di.id,
            di.mbr_id,
            di.ds
        FROM udi.ods_cdp_segmentations_detail_di_new di
        WHERE di.ds = '20260626' and di.id IN (
        1031859,
        1031860,
        1031861,
        1031862,
        1031863,
        1031864
  )
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid  -- 确保唯一性
    ) b ON a.mbr_id = b.unionid;

--
select id,COUNT(1) from uat.ai_sale_uplift_remodelai GROUP BY id;



--- 匹配券id，并
DROP table if EXISTS uat.ai_sale_uplift_remodelai_1119_a;
CREATE TABLE if not EXISTS uat.ai_sale_uplift_remodelai_1119_a as 
WITH table1 as (
    select coupon_type,benefit_name,coupon_name,template_id
            from edw_prd.dwd_mbr_new_coupon_record_df 
            where ds=20260626  GROUP BY 
            coupon_type,benefit_name,coupon_name,template_id
),
table22 as (
    select  
    CASE 
    WHEN id = 1031859 THEN 'h855526796985839616'  -- 8.8折
    WHEN id = 1031860 THEN 'h855525452332011520'  -- 8.5折
    WHEN id = 1031861 THEN 'h855527387784286208'  -- 7.9折
    WHEN id = 1031862 THEN 'h858061579653890048'  -- 8.5折
    WHEN id = 1031863 THEN 'h858062018961096704'  -- 8.5折
    WHEN id = 1031864 THEN NULL                   -- 对照组/无券
    ELSE NULL
END AS 券ID,id,ds,mbr_id from uat.ai_sale_uplift_remodelai 
),
-- 确定券包有券
table2 as (
select a.id,a.券ID,a.ds,a.mbr_id from table22 a where (券ID is not null and  EXISTS (select 1 from edw_prd.dwd_mbr_new_coupon_record_df  b
            where ds=20260626 and a.mbr_id = b.mbr_id and a.券ID = b.template_id and replace(SUBSTR(b.send_time,1,10),'-','') = a.ds))
                OR (券ID is NULL))
--- 绑定label
select  a.id,a.券ID,a.mbr_id,b.coupon_type,b.benefit_name,coupon_name,if(a.券ID is not null,1,0) as treatment,
replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date,a.ds as send_time,
if(sum(if(c.mbr_id is not null,1,0))>=1,1,0) as label 
 from table2 a left JOIN table1 b
on a.券ID = b.template_id
left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20260615) c
    on  a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始 看得分区日期
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.id,a.券ID,a.mbr_id,b.coupon_type,b.benefit_name,coupon_name,a.ds;
;
--

--
-- select * from edw_prd.dwd_mbr_new_coupon_record_df 
--             where ds=20260626  and template_id='h776845124553609216';
-- ----
-- SELECT benefit_name from uat.ai_sale_uplift_remodelai_1119_a GROUP BY benefit_name;
---
SELECT send_time,id,COUNT(1),SUM(label)/COUNT(1) from uat.ai_sale_uplift_remodelai_1119_a 
group by id,send_time;
---
SELECT * from uat.ai_sale_uplift_remodelai_1119_a;

--- 获取特征
DROP table if EXISTS uat.ai_sale_user_id_1119_dx;
create table uat.ai_sale_user_id_1119_dx as 
WITH table1 as (
    select * from uat.ai_sale_uplift_remodelai_1119_a 
)

,id1 as (
    select  use_date from table1
    GROUP BY use_date)
SELECT a.id,a.mbr_id,        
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
   from (select * from uat.ai_sale_uplift_remodelai_1119_a)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
left join alg_prd.dwd_mbr_marketing_model_feature_v2_1 e on a.mbr_id = e.mbr_id and e.ds = a.use_date and e.ds in (select use_date from id1)

;
---
select COUNT(1) from uat.ai_sale_user_id_1119_dx;
--- 去掉编码 

drop table if EXISTS alg_prd.ai_sale_user_id_0707_dx_a;
create table alg_prd.ai_sale_user_id_0707_dx_a LIFECYCLE 30 as 
with city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20260706' GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20260706' and pro_id is not null GROUP BY province_name
)
,coupon_imf as (
            select benefit_name,CASE 
            WHEN benefit_name LIKE '88折%' THEN 8.8
            WHEN benefit_name LIKE '92折%' THEN 9.2
            WHEN benefit_name LIKE '菜品79折%' THEN 7.9
            WHEN benefit_name LIKE '菜品88折%' THEN 8.8
            WHEN benefit_name LIKE '50元代金券%满100元%' THEN 5.0
            WHEN benefit_name LIKE '45元代金券%满300元%' THEN 8.5
            ELSE 10.0
        END AS 折扣,

        CASE 
            WHEN benefit_name LIKE '%最高优惠60%' THEN 60
            WHEN benefit_name LIKE '%满199减30%' THEN 30
            WHEN benefit_name LIKE '%满300减45%' THEN 45
            ELSE 0
        END AS 最高减免金额,

     CASE 
            WHEN benefit_name LIKE '%菜品%' THEN 1
            ELSE 0
        END AS 是否菜品券
from uat.ai_sale_uplift_remodelai_1119_a
group by benefit_name
),
mbr_imf as(
    select a.benefit_name,mbr_id,a.send_time,treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_sale_uplift_remodelai_1119_a a
    left join coupon_imf b on a.benefit_name = b.benefit_name
)
SELECT
  a.id,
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
 FROM uat.ai_sale_user_id_1119_dx a
left join city b on a.city_name = b.city_name
left join city c on a.usually_city = c.city_name
left join pro d on a.province_name = d.province_name
left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time = e1.send_time and a.label = e1.label and a.treatment = e1.treatment
GROUP BY 
a.mbr_id,
a.id,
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
SELECT dish_code,COUNT(1),SUM(label)/COUNT(1) 
from uat.ai_sale_user_id_0707_dx_a 
group by dish_code;
---
SELECT coupon_type,COUNT(1),SUM(label)/COUNT(1) 
from uat.ai_sale_user_id_0707_dx_a  GROUP BY coupon_type;


---
select COUNT(1) from uat.ai_sale_user_id_0707_dx_a;


--
select id,mbr_id,COUNT(1) 
from uat.ai_sale_user_id_0707_dx_a GROUP BY id,mbr_id HAVING COUNT(1)>1;
