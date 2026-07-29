


---- 
INSERT OVERWRITE TABLE alg_prd.dwd_mbr_marketing_model_feature_v3_df PARTITION(ds='${bizdate}')

WITH table3y AS 
(
    SELECT  mbr_id
            ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type) AS activity_parent_type
            ,SUM(IF(is_hx = 'Y',1,0)) AS hx_num
            ,SUM(IF(is_hx = 'Y',1,0)) / COUNT(1) AS hx_rate
            ,COUNT(1) AS cd_num
            ,SUM(IF(discount_price IS NOT NULL,discount_price,0)) / SUM(IF(discount_price IS NOT NULL,1,0)) AS avg_discount_price
    FROM    edw_prd.dwd_mbr_new_coupon_record_df
    WHERE   ds = '20251207'
    AND     template_name NOT LIKE "%测试%"
    AND     start_time > DATEADD(TO_DATE(ds,'yyyymmdd'),-1095,'dd')
    GROUP BY mbr_id
             ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type)
)
,table1y AS 
(
    SELECT  mbr_id
            ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type) AS activity_parent_type
            ,SUM(IF(is_hx = 'Y',1,0)) AS hx_num
            ,SUM(IF(is_hx = 'Y',1,0)) / COUNT(1) AS hx_rate
            ,COUNT(1) AS cd_num
            ,SUM(IF(discount_price IS NOT NULL,discount_price,0)) / SUM(IF(discount_price IS NOT NULL,1,0)) AS avg_discount_price
    FROM    edw_prd.dwd_mbr_new_coupon_record_df
    WHERE   ds = '20251207'
    AND     template_name NOT LIKE "%测试%"
    AND     start_time > DATEADD(TO_DATE(ds,'yyyymmdd'),-365,'dd')
    GROUP BY mbr_id
             ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type)
)
,table3m AS 
(
    SELECT  mbr_id
            ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type) AS activity_parent_type
            ,SUM(IF(is_hx = 'Y',1,0)) AS hx_num
            ,SUM(IF(is_hx = 'Y',1,0)) / COUNT(1) AS hx_rate
            ,COUNT(1) AS cd_num
            ,SUM(IF(discount_price IS NOT NULL,discount_price,0)) / SUM(IF(discount_price IS NOT NULL,1,0)) AS avg_discount_price
    FROM    edw_prd.dwd_mbr_new_coupon_record_df
    WHERE   ds = '${bizdate}'
    AND     template_name NOT LIKE "%测试%"
    AND     start_time > DATEADD(TO_DATE(ds,'yyyymmdd'),-90,'dd')
    GROUP BY mbr_id
             ,IF(activity_parent_type IN ('天猫','抖音','支付宝','快手'),'电商平台',activity_parent_type)
),
mbr_unique as (
    SELECT
  mbr_id,
  reg_channel,
  mbr_sex_code
 FROM cmdm.dim_mbr_basic
 WHERE ds = '${bizdate}'
)
SELECT  a.mbr_id
        ,a.reg_channel
        ,a.mbr_sex_code
        ,b.hx_num AS jztf_hx_num_1096
        ,b.hx_rate AS jztf_hx_rate_1096
        ,b.cd_num AS jztf_cd_num_1096
        ,b.avg_discount_price AS jztf_avg_discount_price_1096
        ,c.hx_num AS jztf_hx_num_365
        ,c.hx_rate AS jztf_hx_rate_365
        ,c.cd_num AS jztf_cd_num_365
        ,c.avg_discount_price AS jztf_avg_discount_price_365
        ,d.hx_num AS jztf_hx_num_90
        ,d.hx_rate AS jztf_hx_rate_90
        ,d.cd_num AS jztf_cd_num_90
        ,d.avg_discount_price AS jztf_avg_discount_price_90
        ,e1.hx_num as hyqy_hx_num_365
        ,e1.hx_rate as hyqy_hx_rate_365
        ,e1.cd_num as hyqy_cd_num_365
        ,e1.avg_discount_price as hyqy_avg_discount_price_365
        ,f.hx_num as hyqy_hx_num_90
        ,f.hx_rate as hyqy_hx_rate_90
        ,f.cd_num as hyqy_cd_num_90
        ,f.avg_discount_price as hyqy_avg_discount_price_90
        ,cur_score,
        freeze_score,
        cur_growth,
        overdue_score_next1m,
        overdue_score_next2m,
        effect_growth_next1m,
        overdue_growth_next1m,
        mbr_cur_score
FROM    mbr_unique a
LEFT JOIN table3y b
ON      a.mbr_id = b.mbr_id
AND     b.activity_parent_type = '精准投放'
LEFT JOIN table1y c
ON      a.mbr_id = c.mbr_id
AND     c.activity_parent_type = '精准投放'
LEFT JOIN table3m d
ON      a.mbr_id = d.mbr_id
AND     d.activity_parent_type = '精准投放'
LEFT JOIN table1y e1
ON      a.mbr_id = e1.mbr_id
AND     e1.activity_parent_type = '会员权益'
LEFT JOIN table3m f
ON      a.mbr_id = f.mbr_id
AND     f.activity_parent_type = '会员权益'
left join edw_prd.dws_mbr_score_growth_df g
on a.mbr_id = g.mbr_id
and g.ds = '${bizdate}'

;

---
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_mbr_marketing_model_feature_v3_df(
-- 	    mbr_id STRING,
-- 	 reg_channel STRING,
-- 	 mbr_sex_code BIGINT,
-- 	 jztf_hx_num_1096 BIGINT,
-- 	 jztf_hx_rate_1096 DOUBLE,
-- 	 jztf_cd_num_1096 BIGINT,
-- 	 jztf_avg_discount_price_1096 DOUBLE,
-- 	 jztf_hx_num_365 BIGINT,
-- 	 jztf_hx_rate_365 DOUBLE,
-- 	 jztf_cd_num_365 BIGINT,
-- 	 jztf_avg_discount_price_365 DOUBLE,
-- 	 jztf_hx_num_90 BIGINT,
-- 	 jztf_hx_rate_90 DOUBLE,
-- 	 jztf_cd_num_90 BIGINT,
-- 	 jztf_avg_discount_price_90 DOUBLE,
-- 	 hyqy_hx_num_365 BIGINT,
-- 	 hyqy_hx_rate_365 DOUBLE,
-- 	 hyqy_cd_num_365 BIGINT,
-- 	 hyqy_avg_discount_price_365 DOUBLE,
-- 	 hyqy_hx_num_90 BIGINT,
-- 	 hyqy_hx_rate_90 DOUBLE,
-- 	 hyqy_cd_num_90 BIGINT,
-- 	 hyqy_avg_discount_price_90 DOUBLE,
-- 	 cur_score BIGINT,
-- 	 freeze_score BIGINT,
-- 	 cur_growth BIGINT,
-- 	 overdue_score_next1m BIGINT,
-- 	 overdue_score_next2m BIGINT,
-- 	 effect_growth_next1m BIGINT,
-- 	 overdue_growth_next1m BIGINT,
-- 	 mbr_cur_score BIGINT) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='营销特征表3-1209新增') 
-- LIFECYCLE 365;

SELECT
  mbr_id,
  reg_channel,
  mbr_sex_code,
  jztf_hx_num_1096,
  jztf_hx_rate_1096,
  jztf_cd_num_1096,
  jztf_avg_discount_price_1096,
  jztf_hx_num_365,
  jztf_hx_rate_365,
  jztf_cd_num_365,
  jztf_avg_discount_price_365,
  jztf_hx_num_90,
  jztf_hx_rate_90,
  jztf_cd_num_90,
  jztf_avg_discount_price_90,
  hyqy_hx_num_365,
  hyqy_hx_rate_365,
  hyqy_cd_num_365,
  hyqy_avg_discount_price_365,
  hyqy_hx_num_90,
  hyqy_hx_rate_90,
  hyqy_cd_num_90,
  hyqy_avg_discount_price_90,
  cur_score,
  freeze_score,
  cur_growth,
  overdue_score_next1m,
  overdue_score_next2m,
  effect_growth_next1m,
  overdue_growth_next1m,
  mbr_cur_score,
  ds
 FROM alg_prd.dwd_mbr_marketing_model_feature_v3_df
 WHERE ds = '20251209';