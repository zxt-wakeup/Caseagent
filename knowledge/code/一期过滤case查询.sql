SELECT
  *
 FROM alg_prd.ai_marking_mbr_uplift_record
 WHERE ds = '20250918' and config_id='100144' and type='select';

 ----data_mbr_id.query('mbr_id==')
 SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250919
                        AND     di.id IN (1017491)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;


CREATE table uat.ai_marketing_filter_case_search as 
with table1 as ( SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250919
                        AND     di.id IN (1017491)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id)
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
  area_city_id_init,
  area_city_id_usually,
  pro_id,
  send_time_day,
  ds
 FROM alg_prd.ads_message_uplift_forecast_di
 WHERE ds = '20250918' and mbr_id in (select mbr_id FROM  table1);

 ---
 select COUNT(1) from  uat.ai_marketing_filter_case_search;