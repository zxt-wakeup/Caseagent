--@exclude_input=alg_prd.hzy_duanxin_three_forecast1
-- drop table if EXISTS alg_prd.ads_message_uplift_forecast_di;
-- create table alg_prd.ads_message_uplift_forecast_di as 
WITH   table0 as (
    select mbr_id from(select mbr_id FROM cmdm.dim_mbr_basic
 WHERE ds =${bizdate} and  mbr_status_code=0)),
 city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = ${bizdate} GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = ${bizdate} and pro_id is not null GROUP BY province_name
)

insert overwrite table alg_prd.ads_message_uplift_forecast_di partition(ds='${today}')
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
  d.last_m,
  d.last_q,
  d.last_dw,
  d.last_wk,
  d.df_last_expense_time,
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
  d.usually_city_times,
  d.is_qw,
    b1.area_city_id as area_city_id_init
  ,c1.area_city_id as area_city_id_usually,
  d1.pro_id,
  '${today}' as send_time_day
   from table0  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = ${bizdate}
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = ${bizdate} 
left join city b1 on d.city_name = b1.city_name
left join city c1 on d.usually_city = c1.city_name
left join pro d1 on d.province_name = d1.province_name
where  c.is_emp is null and c.is_hkh=0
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
  b1.area_city_id 
  ,c1.area_city_id 
  ,d1.pro_id
;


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
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_message_uplift_forecast_di(
-- 	mbr_id STRING,
-- 	 mbr_level_name INT,
-- 	 avg_money DOUBLE,
-- 	 avg_reduce_money DOUBLE,
-- 	 reg_time STRING,
-- 	 bill_count STRING,
-- 	 account_money DOUBLE,
-- 	 bill_count_3 STRING,
-- 	 account_money_3 DOUBLE,
-- 	 bill_cycle STRING,
-- 	 dissipate_psd DOUBLE,
-- 	 if_silent INT,
-- 	 if_lower_price INT,
-- 	 max_account_money DOUBLE,
-- 	 account_money_psd DOUBLE,
-- 	 dish_code STRING,
-- 	 reduce_money DOUBLE,
-- 	 average_reduce_money DOUBLE,
-- 	 bill_pre_pro DOUBLE,
-- 	 reduce_money_pro DOUBLE,
-- 	 max_reduce_money DOUBLE,
-- 	 coupons_count BIGINT,
-- 	 hx_pro DOUBLE,
-- 	 min_coupons BIGINT,
-- 	 min_coupons_hx BIGINT,
-- 	 min_coupons_hx_pro DOUBLE,
-- 	 max_coupons BIGINT,
-- 	 max_coupons_hx BIGINT,
-- 	 max_coupons_hx_pro DOUBLE,
-- 	 if_awaken INT,
-- 	 reduce_money_book_pro STRING,
-- 	 if_silent_1 INT,
-- 	 if_silent_2 INT,
-- 	 last_m INT,
-- 	 last_q INT,
-- 	 last_dw INT,
-- 	 last_wk BIGINT,
-- 	 df_last_expense_time INT,
-- 	 most_fre_m INT,
-- 	 m_ar_times BIGINT,
-- 	 most_freq_q INT,
-- 	 q_ar_times BIGINT,
-- 	 most_freq_w BIGINT,
-- 	 w_ar_times BIGINT,
-- 	 avg_discount DOUBLE,
-- 	 avg_person DOUBLE,
-- 	 median_person DOUBLE,
-- 	 min_account DOUBLE,
-- 	 max_account DOUBLE,
-- 	 median_account DOUBLE,
-- 	 min_reduce DOUBLE,
-- 	 max_reduce DOUBLE,
-- 	 median_reduce DOUBLE,
-- 	 avg_discount_2 DOUBLE,
-- 	 avg_per_discount_2 DOUBLE,
-- 	 avg_per_account_2 DOUBLE,
-- 	 usually_city_times INT,
-- 	 is_qw INT,
-- 	 area_city_id_init STRING,
-- 	 area_city_id_usually STRING,
-- 	 pro_id STRING,
-- 	 send_time_day STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='uplift特征数据') 
-- LIFECYCLE 90;

-- SELECT count(1) from alg_prd.ads_message_uplift_forecast_di 
-- WHERE ds=MAX_PT('alg_prd.ads_message_uplift_forecast_di');