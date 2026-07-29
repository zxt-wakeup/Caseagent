--odps sql 
--********************************************************************--
--创建时间:2025-12-09 18:11:26
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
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
    WHERE   ds = '${bizdate}'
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
    WHERE   ds ='${bizdate}'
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