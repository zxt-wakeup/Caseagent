
SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1009950) and ds >=20250122
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id;


-- 限制客单价 200 - 400 
drop table if EXISTS hzy_wechat_three_forecast1_250122;
create table hzy_wechat_three_forecast1_250122 as 
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1009950) and ds =20250122
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT
  mbr_id,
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
  city_name,
  province_name,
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
  is_qw
 FROM (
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
  d.is_qw
   from table0  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = MAX_PT('alg_prd.dwd_mbr_marketing_df')
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = MAX_PT('alg_prd.dwd_mbr_marketing_model_feature_v1_df') 
where c.is_stu is null and c.is_emp is null and c.is_hkh=0 and c.avg_money>=200 and c.avg_money <=400) 
GROUP BY   mbr_id,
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
  city_name,
  province_name,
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
  is_qw;
--
select mbr_id,COUNT(1) from hzy_wechat_three_forecast1_250122 GROUP BY mbr_id HAVING COUNT(1)>1;
select COUNT(1) from hzy_wechat_three_forecast1_250122;
select COUNT(DISTINCT mbr_id) from hzy_wechat_three_forecast1_250122; --avg_money
--

select COUNT(1) from hzy_wechat_three_forecast1_250122 where avg_money>=200 and avg_money <=400;
--
select * from hzy_wechat_three_forecast1_250122;
-- 
SELECT rom hzy_wechat_three_forecast1;
-- WITH   table0 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN (1005556, 1005555) and ds >20240810 and ds<20240901
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
-- SELECT d.is_qw,count(1)
--    from table0  a
-- left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = MAX_PT('alg_prd.dwd_mbr_marketing_df')
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = MAX_PT('alg_prd.dwd_mbr_marketing_model_feature_v1_df') 
-- where c.is_stu is null and c.is_emp is null and c.is_hkh=0
-- GROUP BY d.is_qw;

-- select * from hzy_duanxin_three_forecast;

-- SELECT id, mbr_id,ds
-- FROM uds.ads_cdp_segmentations_detail_di
-- WHERE id IN (1008038) and ds >20241111;

-- select * from udi.ods_cdp_segmentations_detail_di_analysis 
-- where ds>20241111
-- AND  cdp_id IN (1008038);


-- select cdp_id from udi.ods_cdp_segmentations_detail_di_analysis 
-- where ds=20241113 GROUP BY cdp_id;
--

-- SELECT id
-- FROM uds.ads_cdp_segmentations_detail_di
-- WHERE ds >20241111 GROUP BY id;

-- SELECT mbr_id from udi.src_cdp_segmentations_detail_di_new where ds ='20241114' and s_id='1008038';

-- select is_qw,COUNT(1) from hzy_duanxin_three_forecast1 GROUP BY    is_qw;
DROP TABLE  if EXISTS hzy_linshi_mbr_type_1120;
CREATE table hzy_linshi_mbr_type_1120 as 
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008258) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
 table1 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008259) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT mbr_id,1 as TYPE  from table0
UNION 
SELECT mbr_id,2 as TYPE  from table1;

select mbr_id,COUNT(1) from hzy_linshi_mbr_type_1120 GROUP BY mbr_id ;
select COUNT(1) from hzy_linshi_mbr_type_1120;
select COUNT(DISTINCT mbr_id) from hzy_linshi_mbr_type_1120;


-- WITH   table0 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN (1008258,1008259) and ds >20241111
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT type,COUNT(1) from hzy_linshi_mbr_type_1120 GROUP BY TYPE;

--- 
SELECT a.mbr_id,avg(b.reduce_money) from hzy_linshi_mbr_type_1120 a LEFT JOIN ( SELECT * from edw_prd.dws_mbr_pos_bill_di a where a.ds >0  AND account_money > 0) b
on a.mbr_id=b.mbr_id GROUP BY a.mbr_id;
--
SELECT avg(b.reduce_money),avg(account_money),AVG(bill_origin_money) from volce_cdp.ads_algo_mbr_coupon_type_twentypb_di a LEFT JOIN ( SELECT * from edw_prd.dws_mbr_pos_bill_di a where a.ds >0  AND account_money > 0) b
on a.mbr_id=b.mbr_id where a.ds='20240901';



---
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di
        WHERE s_id IN (1009612) and ds >=20250106 and ds<=20250109
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT COUNT(1) from table0;

--
WITH   table0 as (
    SELECT mbr_id,ds from(
    SELECT a.id, a.ds,if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1009612) and ds = 20250107
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id,ds)
select COUNT(1) from table0;
