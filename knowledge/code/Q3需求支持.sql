--odps sql 
--********************************************************************--
--创建时间:2026-07-22 17:36:04
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--- dwd_mbr_marketing_model_feature_v2_1   ads_message_uplift_forecast_di

-- 
CREATE TABLE IF NOT EXISTS argo_2.dwd_mbr_marketing_package_cdp_id(
	mbr_id STRING COMMENT '会员ID'
) 
PARTITIONED BY (ds STRING,cdp_id string) STORED AS aliorc 
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='用户\人群包映射') 
LIFECYCLE 700;

---
SELECT
  mbr_id,
  ds,
  cdp_id
 FROM argo_2.dwd_mbr_marketing_package_cdp_id
 WHERE ds = '20260722' 
 AND cdp_id = '10001';


---- 用户特征数据
DROP TABLE IF EXISTS argo_2.ai_mark_offline_uplift_linshi;
CREATE TABLE argo_2.ai_mark_offline_uplift_linshi
LIFECYCLE 30 AS

WITH cdp_user AS (
    SELECT DISTINCT
        mbr_id
    FROM argo_2.dwd_mbr_marketing_package_cdp_id
    WHERE ds = '${today}'
      AND cdp_id = '10001'
),

consume_feature AS (
    SELECT
        mbr_id,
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
    FROM alg_prd.dwd_mbr_marketing_model_feature_v2_1
    WHERE ds = '${yesterday}'
),

uplift_feature AS (
    SELECT
        a.mbr_id,
        a.mbr_level_name,
        a.avg_money,
        a.avg_reduce_money,
        a.reg_time,
        a.bill_count,
        a.account_money,
        a.bill_count_3,
        a.account_money_3,
        a.bill_cycle,
        a.dissipate_psd,
        a.if_silent,
        a.if_lower_price,
        a.max_account_money,
        a.account_money_psd,
        a.dish_code,
        a.reduce_money,
        a.average_reduce_money,
        a.bill_pre_pro,
        a.reduce_money_pro,
        a.max_reduce_money,
        a.coupons_count,
        a.hx_pro,
        a.min_coupons,
        a.min_coupons_hx,
        a.min_coupons_hx_pro,
        a.max_coupons,
        a.max_coupons_hx,
        a.max_coupons_hx_pro,
        a.if_awaken,
        a.reduce_money_book_pro,
        a.if_silent_1,
        a.if_silent_2,
        a.last_m,
        a.last_q,
        a.last_dw,
        a.last_wk,
        a.df_last_expense_time,
        a.most_fre_m,
        a.m_ar_times,
        a.most_freq_q,
        a.q_ar_times,
        a.most_freq_w,
        a.w_ar_times,
        a.avg_discount,
        a.avg_person,
        a.median_person,
        a.min_account,
        a.max_account,
        a.median_account,
        a.min_reduce,
        a.max_reduce,
        a.median_reduce,
        a.avg_discount_2,
        a.avg_per_discount_2,
        a.avg_per_account_2,
        a.usually_city_times,
        a.is_qw,
        a.area_city_id_init,
        a.area_city_id_usually,
        a.pro_id,
        a.send_time_day
    FROM alg_prd.ads_message_uplift_forecast_di a
    INNER JOIN cdp_user c
        ON a.mbr_id = c.mbr_id
    WHERE a.ds = '${today}'
)

SELECT
    b.mbr_id,
    b.mbr_level_name,
    b.avg_money,
    b.avg_reduce_money,
    b.reg_time,
    b.bill_count,
    b.account_money,
    b.bill_count_3,
    b.account_money_3,
    b.bill_cycle,
    b.dissipate_psd,
    b.if_silent,
    b.if_lower_price,
    b.max_account_money,
    b.account_money_psd,
    b.dish_code,
    b.reduce_money,
    b.average_reduce_money,
    b.bill_pre_pro,
    b.reduce_money_pro,
    b.max_reduce_money,
    b.coupons_count,
    b.hx_pro,
    b.min_coupons,
    b.min_coupons_hx,
    b.min_coupons_hx_pro,
    b.max_coupons,
    b.max_coupons_hx,
    b.max_coupons_hx_pro,
    b.if_awaken,
    b.reduce_money_book_pro,
    b.if_silent_1,
    b.if_silent_2,
    b.last_m,
    b.last_q,
    b.last_dw,
    b.last_wk,
    b.df_last_expense_time,
    b.most_fre_m,
    b.m_ar_times,
    b.most_freq_q,
    b.q_ar_times,
    b.most_freq_w,
    b.w_ar_times,
    b.avg_discount,
    b.avg_person,
    b.median_person,
    b.min_account,
    b.max_account,
    b.median_account,
    b.min_reduce,
    b.max_reduce,
    b.median_reduce,
    b.avg_discount_2,
    b.avg_per_discount_2,
    b.avg_per_account_2,
    b.usually_city_times,
    b.is_qw,
    b.area_city_id_init,
    b.area_city_id_usually,
    b.pro_id,
    b.send_time_day,
    a.one_month_consume_times,
    a.one_month_avg_account,
    a.one_m_avg_discount,
    a.three_month_consume_times,
    a.three_month_avg_account,
    a.three_m_avg_discount,
    a.six_month_consume_times,
    a.six_month_avg_account,
    a.six_m_avg_discount,
    a.one_year_consume_times,
    a.one_year_avg_account,
    a.one_year_avg_discount,
    a.two_year_consume_times,
    a.two_y_avg_account,
    a.two_y_avg_discount,
    a.three_year_consume_times,
    a.three_year_avg_account,
    a.three_year_avg_discount,
    '${today}' AS ds
FROM uplift_feature b
LEFT JOIN consume_feature a
    ON b.mbr_id = a.mbr_id
;


--
SELECT * from  argo_2.ai_mark_offline_uplift_linshi;
SELECT COUNT(1) from  argo_2.ai_mark_offline_uplift_linshi;