--odps sql 
--********************************************************************--
--创建时间:2022-12-07 15:23:50
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH score AS (
    SELECT member_id AS mbr_id
    ,SUM(          
        IF(type = 1,score,0) 
    )  AS gain_score_total
    ,SUM(          
        IF(type = 2 AND source != "124" ,score,0) 
    )  AS pay_score_total
    ,SUM(          
        IF(type = 2 AND source = "124" ,score,0) 
    )  AS loss_score_total
    ,SUM(          
        IF(type = 1 AND invalid = 1 ,remain,0) 
    )  AS current_score
    FROM udi.ods_mbr_score_detail_di
    WHERE ds=${bizdate} 
    GROUP BY member_id
),
coupon AS (
    SELECT 
        a.mbr_id
        ,SUM(a.discount_price) AS gain_coupon_total
        ,SUM(IF(a.is_hx='Y',a.discount_price,0)) AS pay_coupon_total
        ,SUM(IF(a.is_hx='N' and a.is_available='N',a.discount_price,0)) AS loss_coupon_total
        ,SUM(IF(a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_coupon
        ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城'),a.discount_price,0)) AS score_coupon_total
        ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='Y',a.discount_price,0)) AS pay_score_coupon_total
        ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_score_coupon
    FROM
    (
        SELECT mbr_id,discount_price,is_hx,is_available,channel,activity_id FROM
            edw_prd.dwd_mbr_coupon_record_df
        WHERE ds=${bizdate} 
    ) a LEFT OUTER JOIN (
        SELECT
            id,name as activity_name
        FROM
            udi.ods_marketing_activity_df
        WHERE ds=${bizdate}
        AND channel = 6 and (name not like '%银行%' and name not like '%广发%')
    ) b ON a.activity_id = b.id
    LEFT OUTER JOIN (
        select activity_id,round(avg(discount_price),1) as actual_discount_price FROM edw_prd.dwd_mbr_coupon_record_df
        WHERE ds=${bizdate} and is_hx='Y' and is_available='N' and discount_price is not null group by activity_id
    ) c ON a.activity_id = c.activity_id
    GROUP BY a.mbr_id
),
rslt AS (
SELECT
    nvl(score.mbr_id,coupon.mbr_id) AS mbr_id
    ,nvl(gain_score_total,0) AS gain_score_total
    ,nvl(pay_score_total,0) AS pay_score_total
    ,nvl(loss_score_total,0) AS loss_score_total
    ,nvl(current_score,0) AS current_score
    ,nvl(gain_coupon_total,0) AS gain_coupon_total
    ,nvl(pay_coupon_total,0) AS pay_coupon_total
    ,nvl(loss_coupon_total,0) AS loss_coupon_total
    ,nvl(current_coupon,0) AS current_coupon
    ,nvl(score_coupon_total,0) AS score_coupon_total
    ,nvl(pay_score_coupon_total,0) AS pay_score_coupon_total
    ,nvl(current_score_coupon,0) AS current_score_coupon
FROM score
FULL OUTER JOIN coupon
ON score.mbr_id = coupon.mbr_id
)
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_mbr_score_coupon_df 
PARTITION (ds='${bizdate}')
select *
from rslt