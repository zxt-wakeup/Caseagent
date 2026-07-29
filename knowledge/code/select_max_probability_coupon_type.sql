SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
and is_hx = 'Y';
-- and remark LIKE "增长中心-会员部-会员运营组-总部发起%"; 


SELECT 
  CASE
    WHEN verify_reduce_money BETWEEN 0 AND 10 THEN '0-10'
    WHEN verify_reduce_money BETWEEN 11 AND 20 THEN '11-20'
    WHEN verify_reduce_money BETWEEN 21 AND 30 THEN '21-30'
    WHEN verify_reduce_money BETWEEN 31 AND 40 THEN '31-40'
    WHEN verify_reduce_money BETWEEN 41 AND 50 THEN '41-50'
    WHEN verify_reduce_money BETWEEN 51 AND 60 THEN '51-60'
    WHEN verify_reduce_money BETWEEN 61 AND 70 THEN '61-70'
    WHEN verify_reduce_money BETWEEN 71 AND 80 THEN '71-80'
    WHEN verify_reduce_money BETWEEN 81 AND 90 THEN '81-90'
    WHEN verify_reduce_money BETWEEN 91 AND 100 THEN '91-100'
    when verify_reduce_money is null then 'NULL'
    ELSE '超过100'
  END AS reduce_money_range,
  COUNT(*) AS count
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
and is_hx = 'Y'
GROUP BY
  reduce_money_range
ORDER BY
  reduce_money_range;
;

---
SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
and is_hx = 'Y' and verify_reduce_money>50;

--
SELECT activity_parent_type,count(1),AVG(verify_reduce_money)
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
and is_hx = 'Y' and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) 
GROUP BY activity_parent_type;

-- 选定区域 
SELECT activity_parent_type,count(1),AVG(verify_reduce_money)
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' 
  GROUP BY activity_parent_type;


DROP TABLE if EXISTS hzy_max_probalility_coupon_select1111;
create table hzy_max_probalility_coupon_select1111 as 
SELECT mbr_id,coupon_name,
        CASE 
            when coupon_name = '全场代金券' then '代金券'
            when coupon_name = '全场折扣券' then '全单折扣券'
            when coupon_name = '单品折扣券' then '菜品折扣券'
            when coupon_name LIKE "单品%" then '菜品券'
            else '匹配错误' 
            end as coupon_name_new,
        sum(if(is_hx='Y',1,0)) as hx_times,
        count(1) as send_times,
        sum(if(is_hx='Y',1,0))/count(1) as verify_probability
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' 
 and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) 
GROUP BY mbr_id,coupon_name;

--
select send_times,count(1) from hzy_max_probalility_coupon_select1111 GROUP BY send_times;
--
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability,
        ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY verify_probability DESC) as rn 
        from hzy_max_probalility_coupon_select1111 where send_times>1 ORDER BY mbr_id;
--
SELECT 
        mbr_id,
        coupon_name,
        coupon_name_new,
        hx_times,
        send_times,
        verify_probability,
        ROW_NUMBER() OVER (PARTITION BY mbr_id, coupon_name, coupon_name_new ORDER BY verify_probability DESC) as rn 
    FROM 
        hzy_max_probalility_coupon_select1111;

--
select a.mbr_id,b.coupon_name,b.coupon_name_new,b.hx_times,b.send_times,b.verify_probability from alg_prd_dev.history_targe_user_message_08 a
LEFT JOIN hzy_max_probalility_coupon_select1111 b
on a.mbr_id = b.mbr_id;

--
SELECT coupon_name,benefit_name
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
send_time>'2020-11-09 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
 and activity_parent_type in ('会员权益','精准投放','私域') and (verify_reduce_money is null or verify_reduce_money<60) 
GROUP BY coupon_name,benefit_name;
-- 
SELECT COUNT(1) from(
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability,
        ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY verify_probability DESC) as rn 
        from hzy_max_probalility_coupon_select1111 where send_times>1) where rn<=2;
--
select COUNT(1)
        from hzy_max_probalility_coupon_select1111 where verify_probability>0;

--

-- model 1 最大券类型，多分类模型 3.1kw
SELECT mbr_id,send_times, coupon_name_new,
    CASE
            WHEN coupon_name_new = '代金券' THEN 1
            WHEN coupon_name_new = '全单折扣券' THEN 2
            WHEN coupon_name_new = '菜品折扣券' THEN 3
            WHEN coupon_name_new = '菜品券' THEN 4
            ELSE 0 -- 如果没有匹配的类型，可以返回0或者其他默认值
        END AS coupon_type_id
    from(
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability,
        ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY verify_probability DESC) as rn 
        from hzy_max_probalility_coupon_select1111 where coupon_name_new!='匹配错误') where rn=1 and verify_probability>0;


-- model2 每种券的核销概率 3.5kw
SELECT COUNT(1) FROM (
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability
  from hzy_max_probalility_coupon_select1111 where send_times>1  and coupon_name_new!='匹配错误');

--
-- model1 
DROP table IF EXISTS hzy_feature_modelv1_maxpro_1111;
create table hzy_feature_modelv1_maxpro_1111 as 
SELECT a.mbr_id,a.coupon_type_id,a.send_times,a.verify_probability,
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
  if(if_silent_2='是',1,0) as if_silent_2
   from (
SELECT mbr_id,send_times, coupon_name_new,
    CASE
            WHEN coupon_name_new = '代金券' THEN 1
            WHEN coupon_name_new = '全单折扣券' THEN 2
            WHEN coupon_name_new = '菜品折扣券' THEN 3
            WHEN coupon_name_new = '菜品券' THEN 4
            ELSE 0 -- 如果没有匹配的类型，可以返回0或者其他默认值
        END AS coupon_type_id,verify_probability
    from(
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability,
        ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY verify_probability DESC) as rn 
        from hzy_max_probalility_coupon_select1111 where coupon_name_new!='匹配错误') where rn=1 and verify_probability>0)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = MAX_PT('alg_prd.dwd_mbr_marketing_df')
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;
---
SELECT * from hzy_feature_modelv1_maxpro_1111;
---
-- model2 
DROP table IF EXISTS hzy_feature_modelv2_maxpro_1111;
create table hzy_feature_modelv2_maxpro_1111 as 
SELECT a.mbr_id,a.coupon_type_id,a.send_times,a.verify_probability,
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
  if(if_silent_2='是',1,0) as if_silent_2
   from (
SELECT mbr_id,send_times, coupon_name_new,
    CASE
            WHEN coupon_name_new = '代金券' THEN 1
            WHEN coupon_name_new = '全单折扣券' THEN 2
            WHEN coupon_name_new = '菜品折扣券' THEN 3
            WHEN coupon_name_new = '菜品券' THEN 4
            ELSE 0 -- 如果没有匹配的类型，可以返回0或者其他默认值
        END AS coupon_type_id,
        verify_probability
    from(
select mbr_id,coupon_name,coupon_name_new,hx_times,send_times,verify_probability
        from hzy_max_probalility_coupon_select1111 where coupon_name_new!='匹配错误' and send_times>1 and RAND()>0.5))a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id 
and c.ds = MAX_PT('alg_prd.dwd_mbr_marketing_df')
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;

--- 
SELECT COUNT(1) from