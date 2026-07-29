--odps sql 
--********************************************************************--
--创建时间:2025-09-05 15:34:04
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


set odps.sql.type.system.odps2 = true;
-- drop table if exists uat.ai_sale_auto_update1;
-- CREATE TABLE IF NOT EXISTS  uat.ai_sale_auto_update1 LIFECYCLE 90 as 
INSERT OVERWRITE TABLE alg_prd.ai_markting_auto_update_activity PARTITION(ds='${today}')
WITH table1 AS 
(
    SELECT  task_type
            ,task_name
            ,cohort_cdp_id
            ,cohort_cdp_name
            ,cohort_cdp_counts
            ,channel_type_map
            ,is_coupon
            ,channel_message_content_map
            ,p_date
            ,duizhao_cdp_map
            ,CASE   WHEN channel_type_map['278'] IS NOT NULL
                        OR channel_type_map['248'] IS NOT NULL
                        OR channel_type_map['246'] IS NOT NULL
                        OR channel_type_map['56'] IS NOT NULL THEN 1
                    ELSE 0
            END AS is_sms
            ,CASE   WHEN channel_type_map['247'] IS NOT NULL OR channel_type_map['153'] IS NOT NULL THEN 1
                    ELSE 0
            END AS is_coupon2
            ,CASE   WHEN channel_type_map['243'] IS NOT NULL
                        OR channel_type_map['154'] IS NOT NULL
                        OR channel_type_map['152'] IS NOT NULL
                        OR channel_type_map['151'] IS NOT NULL
                        OR channel_type_map['150'] IS NOT NULL
                        OR channel_type_map['149'] IS NOT NULL
                        OR channel_type_map['148'] IS NOT NULL
                        OR channel_type_map['147'] IS NOT NULL
                        OR channel_type_map['146'] IS NOT NULL
                        OR channel_type_map['55'] IS NOT NULL THEN 1
                    ELSE 0
            END AS is_private
            ,MAP_VALUES(channel_message_content_map)[0] AS wenan
            ,MAP_KEYS(duizhao_cdp_map) AS duizhaozu_cdp_id
            ,template_id
            ,template_type
    FROM    edw_prd.dws_mbr_gmp_cdp_mapping_sum_df
    WHERE   ds = '${bizdate}' AND cohort_cdp_counts is not NULL 
    AND     task_name LIKE "%市场部_用户增长组->总部发起->精准%"
)
,quan_xinxi AS 
(
    SELECT  cohort_cdp_id
            ,p_date
            ,template_id
            ,template_type
    FROM    table1
    WHERE   template_id IS NOT NULL
    GROUP BY cohort_cdp_id
             ,p_date
             ,template_id
             ,template_type
)
,table2 AS 
(
    SELECT  task_type
            ,task_name
            ,cohort_cdp_id
            ,cohort_cdp_name
            ,cohort_cdp_counts
            ,p_date
            ,duizhaozu_cdp_id
            ,SUM(is_sms) AS is_dx
            ,SUM(is_coupon2) AS is_coupon2
            ,SUM(is_private) AS is_private
    FROM    table1
    GROUP BY task_type
             ,task_name
             ,cohort_cdp_id
             ,cohort_cdp_name
             ,cohort_cdp_counts
             ,p_date
             ,duizhaozu_cdp_id
)
,wenan_xin AS 
(
    SELECT  cohort_cdp_id
            ,p_date
            ,wenan
    FROM    table1
    WHERE   wenan IS NOT NULL
    GROUP BY cohort_cdp_id
             ,p_date
             ,wenan
),
base_data as(
SELECT  a.*
        ,b.template_id
        ,b.template_type
        ,c.wenan
FROM    table2 a
LEFT JOIN quan_xinxi b
ON      a.cohort_cdp_id = b.cohort_cdp_id
AND     a.p_date = b.p_date
LEFT JOIN wenan_xin c
ON      a.cohort_cdp_id = c.cohort_cdp_id
AND     a.p_date = c.p_date)
select * from base_data where is_coupon2 = 0
;

--
-- select * from  alg_prd.ai_markting_auto_update_activity where ds = '${month}';
-- --
-- -- SELECT * from uat.ai_sale_auto_update1 
-- -- where task_name like "%365天%" and p_date>20250801;
-- --
-- select * from  alg_prd.ai_markting_auto_update_activity where ds = '${month}' 
--         and task_name like "%365天%" and p_date>20250801;
-- select count(1) from(SELECT id,mbr_id,ds from uat.ai_sale_auto_update2 GROUP BY id,mbr_id,ds);
-- select count(1) from  uat.ai_sale_auto_update2;
-- -- 获取mbrid
drop TABLE if EXISTS uat.ai_sale_auto_update2;
CREATE table if not exists uat.ai_sale_auto_update2 LIFECYCLE 90 as
SELECT 
    a.id,
    COALESCE(b.mbr_id, a.mbr_id) AS mbr_id,
    a.ds   -- 优先取关联后的mbr_id
FROM (
    SELECT 
        di.id,
        di.mbr_id,
        di.ds
    FROM udi.ods_cdp_segmentations_detail_di_new di
    JOIN (
        SELECT cohort_cdp_id,p_date
        FROM alg_prd.ai_markting_auto_update_activity where (is_dx=1 or is_private=1) AND ds='${today}'
    ) map ON di.id = map.cohort_cdp_id AND di.ds = map.p_date  -- 动态关联目标日期
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid  -- 确保唯一性
) b ON a.mbr_id = b.unionid
GROUP BY a.id,COALESCE(b.mbr_id, a.mbr_id),a.ds;


---
-- SELECT  COUNT(1) from uat.ai_sale_auto_update2 where ds>=20250801 and id = '1017490';

-- 获取对应的特征
select id,count(1) from uat.ai_sale_advertising_b_feature_0909_A GROUP BY id;
--
DROP table if EXISTS uat.ai_sale_advertising_b_feature_0909_A;
create table uat.ai_sale_advertising_b_feature_0909_A as
with table1 as (
select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
 from (select id,mbr_id,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date,ds  from  uat.ai_sale_auto_update2 where ds>='${last30day}') a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.mbr_id,a.ds,a.id,use_date),
table2_sample as (  -- 修改后的table2逻辑
    SELECT 
        ds,id,use_date,label,mbr_id,
        ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
    FROM table1 
),
table2 AS (  -- 最终合并结果
    SELECT * FROM table2_sample
),
city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') and pro_id is not null GROUP BY province_name
)
SELECT a.mbr_id,a.id,a.label,        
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
  b1.area_city_id as last_city,
  d1.pro_id,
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
  c1.area_city_id as usually_city,
  d.usually_city_times,
  d.is_qw,
  a.ds as send_time_day,
  d2.one_month_consume_times,
  d2.one_month_avg_account,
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
  d2.three_year_avg_discount,
  RAND() as random_num -- 用来拆分实验组、对照组
   from table2  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from table2 GROUP BY use_date)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from table2 GROUP BY use_date) 
left join city b1 on d.city_name = b1.city_name
left join city c1 on d.usually_city = c1.city_name
left join pro d1 on d.province_name = d1.province_name
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_1 d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 
;

-- 拆分训练、验证数据
INSERT OVERWRITE TABLE alg_prd.ai_markting_auto_update_advertise_feature_mf PARTITION(ds='${today}',type='train')
WITH table1 as(
SELECT *
from uat.ai_sale_advertising_b_feature_0909_A
WHERE RANd(42)>0.05),
table2 as(
    select * from table1 where label=1
    UNION 
    select * from table1 where label=0 and RAND(41)<0.1
)
SELECT 
 mbr_id,
  id,
  label,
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
  last_expense_time,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  last_city,
  pro_id,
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
  usually_city,
  usually_city_times,
  is_qw,
  send_time_day,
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
  three_year_avg_discount from table2;

--
INSERT OVERWRITE TABLE alg_prd.ai_markting_auto_update_advertise_feature_mf PARTITION(ds='${today}',type='valid')
SELECT 
 mbr_id,
  id,
  label,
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
  last_expense_time,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  last_city,
  pro_id,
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
  usually_city,
  usually_city_times,
  is_qw,
  send_time_day,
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
from uat.ai_sale_advertising_b_feature_0909_A
WHERE RANd(42)<=0.05
;


-- ---
-- select id,label,COUNT(1) 
-- from uat.ai_sale_advertising_b_feature_0909_A 
-- GROUP BY label,id;

-- ---
-- select COUNT(1) from alg_prd_dev.ai_markting_auto_update_advertise_feature_mf
--  where ds='${month}' and type='train' and mbr_id is NULL ;

--  --
--  SELECT cohort_cdp_id as id,wenan,IF(is_dx=1,1,0) as chanel
--         FROM uat.ai_sale_auto_update1 where p_date>=20250801 and (is_dx=1 or is_private=1);
-- CREATE table uat.ai_markting_auto_update_advertise_feature_mf_train_sample as
-- SELECT *
-- FROM alg_prd_dev.ai_markting_auto_update_advertise_feature_mf
-- where ds='${month}' and type='train' and RAND()<0.2

-- ;


-- ----
-- SELECT cohort_cdp_id as id,wenan as 文案,IF(is_dx=1,1,2) as channel
--             FROM uat.ai_sale_auto_update1 where p_date>=20250801 and (is_dx=1 or is_private=1) 
--             and cohort_cdp_id is not null;

-----
SELECT
  mbr_id,id,count(1)
 FROM alg_prd.ai_markting_auto_update_advertise_feature_mf
 WHERE ds = '20251005' 
 AND type = 'valid' GROUP BY mbr_id,id; 



 ---
 drop table if EXISTS uat.ai_marketing_linshi_1010;
 CREATE table uat.ai_marketing_linshi_1010 as 
 select * from 
 alg_prd.ai_markting_auto_update_advertise_feature_mf
 where ds='20251005' and type='valid' and RAND()<0.2;