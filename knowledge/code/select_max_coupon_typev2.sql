-- SELECT coupon_name from alg_prd_dev.history_targe_user_message_08_linshi1 GROUP BY coupon_name;

-- SELECT *
-- FROM edw_prd.dwd_mbr_new_coupon_record_df a
-- WHERE ds = '20240830'and send_time>'2024-08-01 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
-- and remark LIKE "增长中心-会员部-会员运营组-总部发起%"; 

-- -- hx 970w whx 9200w
-- SELECT COUNT(1) FROM (
-- SELECT coupon_name,benefit_name,        
--         CASE 
--             when coupon_name = '全场代金券' then '代金券'
--             when coupon_name = '全场折扣券' then '全单折扣券'
--             when coupon_name = '单品折扣券' then '菜品折扣券'
--             when coupon_name LIKE "单品%" then '菜品券'
--             else '匹配错误' 
--             end as coupon_name_new
--         ,send_time,is_hx
-- FROM edw_prd.dwd_mbr_new_coupon_record_df a
-- WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
-- send_time>'2024-06-01 15:16:53' 
--  and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60)) where is_hx = 'N' and coupon_name_new!='匹配错误';
-- --- 8663w
-- --- 8306w
-- WITH table1 as (
--     SELECT * from  edw_prd.dwd_mbr_new_coupon_record_df b
-- WHERE b.ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
-- b.send_time>'2024-06-01 15:16:53' 
--  and b.activity_parent_type in ('会员权益','精准投放','私域') 
--  and (b.verify_reduce_money is null or b.verify_reduce_money<60) 
--  and b.is_hx = 'Y' 
-- )
-- SELECT COUNT(1) FROM (
-- SELECT coupon_name,benefit_name,        
--         CASE 
--             when coupon_name = '全场代金券' then '代金券'
--             when coupon_name = '全场折扣券' then '全单折扣券'
--             when coupon_name = '单品折扣券' then '菜品折扣券'
--             when coupon_name LIKE "单品%" then '菜品券'
--             else '匹配错误' 
--             end as coupon_name_new
--         ,send_time,is_hx
-- FROM edw_prd.dwd_mbr_new_coupon_record_df a
-- WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
-- send_time>'2024-06-01 15:16:53' 
--  and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) and is_hx = 'N'
--  and not EXISTS (SELECT * from table1 b
--  WHERE a.mbr_id = b.mbr_id and ((a.effective_start_time>= cast(date_sub(b.effective_start_time,20) as DATETIME ) and a.effective_start_time <=cast(date_sub(b.effective_end_time,-20) as DATETIME )) 
--     or (a.effective_end_time>= cast(date_sub(b.effective_start_time,20) as DATETIME ) and a.effective_end_time <=cast(date_sub(b.effective_end_time,-20) as DATETIME ))))) where  coupon_name_new!='匹配错误';

-- --- 直接去除正样本中的
-- WITH table1 as (
--     SELECT * from  edw_prd.dwd_mbr_new_coupon_record_df b
-- WHERE b.ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
-- b.send_time>'2024-06-01 15:16:53' 
--  and b.activity_parent_type in ('会员权益','精准投放','私域') 
--  and (b.verify_reduce_money is null or b.verify_reduce_money<60) 
--  and b.is_hx = 'Y' 
-- )
-- SELECT COUNT(1) FROM (
-- SELECT coupon_name,benefit_name,        
--         CASE 
--             when coupon_name = '全场代金券' then '代金券'
--             when coupon_name = '全场折扣券' then '全单折扣券'
--             when coupon_name = '单品折扣券' then '菜品折扣券'
--             when coupon_name LIKE "单品%" then '菜品券'
--             else '匹配错误' 
--             end as coupon_name_new
--         ,send_time,is_hx
-- FROM edw_prd.dwd_mbr_new_coupon_record_df a
-- WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
-- send_time>'2024-06-01 15:16:53' 
--  and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) and is_hx = 'N'
--  and not EXISTS (SELECT * from table1 b
--  WHERE a.mbr_id = b.mbr_id )) where  coupon_name_new!='匹配错误';

--  SELECT cast(date_sub(send_time, 20) as DATETIME ) AS new_date_column,send_time
-- FROM edw_prd.dwd_mbr_new_coupon_record_df a
-- WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df');

--- 
drop TABLE if EXISTS hzy_feature_modelv4_maxpro_1111;
CREATE table hzy_feature_modelv4_maxpro_1111 as
WITH table1 as (
    SELECT * from  edw_prd.dwd_mbr_new_coupon_record_df b
WHERE b.ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
b.send_time>'2024-06-01 15:16:53' 
 and b.activity_parent_type in ('会员权益','精准投放','私域') 
 and (b.verify_reduce_money is null or b.verify_reduce_money<60) 
 and b.is_hx = 'Y' 
),
table2 as (
SELECT * FROM (
SELECT mbr_id,coupon_name,benefit_name,        
        CASE 
            when coupon_name = '全场代金券' then '代金券'
            when coupon_name = '全场折扣券' then '全单折扣券'
            when coupon_name = '单品折扣券' then '菜品折扣券'
            when coupon_name LIKE "单品%" then '菜品券'
            else '匹配错误' 
            end as coupon_name_new
        ,send_time,is_hx,
        replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2024-06-01 15:16:53' 
 and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60)) where is_hx = 'Y' and coupon_name_new!='匹配错误'

),
table3 AS (
SELECT * FROM (
SELECT mbr_id,coupon_name,benefit_name,        
        CASE 
            when coupon_name = '全场代金券' then '代金券'
            when coupon_name = '全场折扣券' then '全单折扣券'
            when coupon_name = '单品折扣券' then '菜品折扣券'
            when coupon_name LIKE "单品%" then '菜品券'
            else '匹配错误' 
            end as coupon_name_new
        ,send_time,is_hx,replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2024-06-01 15:16:53' 
 and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) and is_hx = 'N'
 and not EXISTS (SELECT * from table1 b
 WHERE a.mbr_id = b.mbr_id and ((a.effective_start_time>= cast(date_sub(b.effective_start_time,20) as DATETIME ) and a.effective_start_time <=cast(date_sub(b.effective_end_time,-20) as DATETIME )) 
    or (a.effective_end_time>= cast(date_sub(b.effective_start_time,20) as DATETIME ) and a.effective_end_time <=cast(date_sub(b.effective_end_time,-20) as DATETIME ))))) where  coupon_name_new!='匹配错误')
,table4 as (
SELECT *FROM (
    select * from table2 
    UNION 
    select * from table3 where RAND()>0.5
) 
)
SELECT a.mbr_id,a.is_hx,
                        CASE
                                WHEN coupon_name_new = '代金券' THEN 1
                                WHEN coupon_name_new = '全单折扣券' THEN 2
                                WHEN coupon_name_new = '菜品折扣券' THEN 3
                                WHEN coupon_name_new = '菜品券' THEN 4
                                ELSE 0 -- 如果没有匹配的类型，可以返回0或者其他默认值
                            END AS coupon_type_id
                    ,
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
  d.is_qw
   from table4  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and a.use_data_date = c.ds 
and c.ds in(select use_data_date  from table4 GROUP BY use_data_date)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and a.use_data_date = d.ds 
and d.ds in(select use_data_date  from table4 GROUP BY use_data_date)
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;

---- 


SELECT * FROM (
SELECT mbr_id,coupon_name,benefit_name,        
        CASE 
            when coupon_name = '全场代金券' then '代金券'
            when coupon_name = '全场折扣券' then '全单折扣券'
            when coupon_name = '单品折扣券' then '菜品折扣券'
            when coupon_name LIKE "单品%" then '菜品券'
            else '匹配错误' 
            end as coupon_name_new
        ,send_time,is_hx,
        replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2024-06-01 15:16:53' 
 and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60)) where is_hx = 'Y' and coupon_name_new!='匹配错误';


 SELECT is_qw,COUNT(1) from hzy_feature_modelv4_maxpro_1111 GROUP BY is_qw;