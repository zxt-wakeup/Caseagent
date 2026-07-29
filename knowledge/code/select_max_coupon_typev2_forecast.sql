drop table if EXISTS hzy_duanxin_three_forecast2;
create table hzy_duanxin_three_forecast2 as 
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008118) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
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
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;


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

SELECT mbr_id from udi.src_cdp_segmentations_detail_di_new where ds ='20241114' and s_id='1008038';

select is_qw,COUNT(1) from hzy_duanxin_three_forecast1 GROUP BY    is_qw;