SELECT
  remark,
  activity_id,
  activity_time,
  activity_type,
  activity_status,
  sys_name,
  activity_create_time,
  benefit_type,
  template_id,
  benefit_name,
  template_note,
  template_type,
  template_remark,
  template_product,
  template_store,
  template_creator,
  template_create_time,
  template_status,
  template_efftive_time,
  mbr_id,
  coupon_code,
  coupon_type,
  coupon_name,
  coupon_price,
  channel,
  send_time,
  is_available,
  is_benefit_record,
  is_hx,
  verify,
  hx_shop_id,
  verifi_time,
  check_code,
  discount_price,
  verify_reduce_money,
  note,
  start_time,
  effective_start_time,
  effective_end_time,
  effective_duration,
  cdp_id,
  activity_parent_type,
  template_name,
  activity_department,
  deliver_type,
  ds
 FROM edw_prd.dwd_mbr_new_coupon_record_df
 WHERE ds = '20250824' and substr(effective_start_time,1,10)>'2025-01-01';

 ---
select * from  edw_prd.dwd_mbr_new_coupon_record_df WHERE ds = '20250824';
--- 

---- 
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
    WHERE   ds = '20250901' AND cohort_cdp_counts is not NULL 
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
select * from base_data
;


--
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025082817';

---
SELECT cnt,COUNT(1) as cnt2 from(
 select mbr_id，COUNT(1) as cnt from 
 edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 0 
    AND account_money > 0 GROUP BY mbr_id) GROUP BY cnt;



 ---
 SELECT COUNT(1) from(
 select mbr_id from 
 edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '20240904' 
    AND account_money > 0 GROUP BY mbr_id);

---
-- INSERT OVERWRITE TABLE alg_prd_dev.ads_message_uplift_forecast_di PARTITION(ds)
 select * from alg_prd.ads_message_uplift_forecast_di where ds = '20250904'
 and mbr_id in ( select mbr_id from 
 edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '20240904' 
    AND account_money > 0 GROUP BY mbr_id);

 --
 WITH order_counts AS (
    SELECT cnt, COUNT(1) as user_count
    FROM (
        SELECT mbr_id, COUNT(1) as cnt
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds >= 0 
        AND account_money > 0 
        GROUP BY mbr_id
    ) t
    GROUP BY cnt
)
SELECT 
    o1.cnt as n,
    o1.user_count as n_count,
    o2.user_count as n1_count,
    CASE 
        WHEN o2.user_count IS NULL THEN NULL 
        ELSE ROUND((o1.user_count - o2.user_count) / o1.user_count * 100.0, 2) 
    END as drop_percentage
FROM order_counts o1
LEFT JOIN order_counts o2 ON o1.cnt = o2.cnt - 1
ORDER BY o1.cnt;

---
CREATE TABLE IF NOT EXISTS alg_prd_dev.ai_markting_auto_update_advertise_feature_mf(
	mbr_id STRING,
	 id STRING,
	 `label` INT,
	 mbr_level_name INT,
	 avg_money DOUBLE,
	 avg_reduce_money DOUBLE,
	 reg_time STRING,
	 bill_count STRING,
	 account_money DOUBLE,
	 bill_count_3 STRING,
	 account_money_3 DOUBLE,
	 bill_cycle STRING,
	 dissipate_psd DOUBLE,
	 if_silent INT,
	 if_lower_price INT,
	 max_account_money DOUBLE,
	 account_money_psd DOUBLE,
	 dish_code STRING,
	 reduce_money DOUBLE,
	 average_reduce_money DOUBLE,
	 bill_pre_pro DOUBLE,
	 reduce_money_pro DOUBLE,
	 max_reduce_money DOUBLE,
	 coupons_count BIGINT,
	 hx_pro DOUBLE,
	 min_coupons BIGINT,
	 min_coupons_hx BIGINT,
	 min_coupons_hx_pro DOUBLE,
	 max_coupons BIGINT,
	 max_coupons_hx BIGINT,
	 max_coupons_hx_pro DOUBLE,
	 if_awaken INT,
	 reduce_money_book_pro STRING,
	 if_silent_1 INT,
	 if_silent_2 INT,
	 last_expense_time DATETIME,
	 last_m INT,
	 last_q INT,
	 last_dw INT,
	 last_wk BIGINT,
	 df_last_expense_time INT,
	 last_city STRING,
	 pro_id STRING,
	 most_fre_m INT,
	 m_ar_times BIGINT,
	 most_freq_q INT,
	 q_ar_times BIGINT,
	 most_freq_w BIGINT,
	 w_ar_times BIGINT,
	 avg_discount DOUBLE,
	 avg_person DOUBLE,
	 median_person DOUBLE,
	 min_account DOUBLE,
	 max_account DOUBLE,
	 median_account DOUBLE,
	 min_reduce DOUBLE,
	 max_reduce DOUBLE,
	 median_reduce DOUBLE,
	 avg_discount_2 DOUBLE,
	 avg_per_discount_2 DOUBLE,
	 avg_per_account_2 DOUBLE,
	 usually_city STRING,
	 usually_city_times INT,
	 is_qw INT,
	 send_time_day STRING,
	 one_month_consume_times BIGINT,
	 one_month_avg_account DOUBLE,
	 one_m_avg_discount DOUBLE,
	 three_month_consume_times BIGINT,
	 three_month_avg_account DOUBLE,
	 three_m_avg_discount DOUBLE,
	 six_month_consume_times BIGINT,
	 six_month_avg_account DOUBLE,
	 six_m_avg_discount DOUBLE,
	 one_year_consume_times BIGINT,
	 one_year_avg_account DOUBLE,
	 one_year_avg_discount DOUBLE,
	 two_year_consume_times BIGINT,
	 two_y_avg_account DOUBLE,
	 two_y_avg_discount DOUBLE,
	 three_year_consume_times BIGINT,
	 three_year_avg_account DOUBLE,
	 three_year_avg_discount DOUBLE) 
PARTITIONED BY (ds STRING,type STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='点击率模型自动化更新') 
LIFECYCLE 365;