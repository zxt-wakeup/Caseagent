-- 1.综合优惠拆解：拆解形式同”优惠活动对考核桌数影响拆解“看板，美团抖音下钻至具体活动名称（同渠道营销看板活动名称字段）				
-- 2.单优惠拆解：仅使用一种优惠的账单，各优惠导致考核桌数下降的占比				
-- 3.组合优惠因素拆解：叠加使用多种优惠的账单，各优惠组合导致考核桌数下降的占比				
-- 示例：				
-- 优惠名称 or 优惠组合	使用了该优惠帐单数	导致桌数下降占比		（券优惠金额/账单总优惠金额）*（考核前桌数-考核桌数）
-- 渠道优惠_pos粒度
CREATE TABLE alg_prd_dev.pos_activity_tmp_0914
LIFECYCLE 1 AS
WITH bill AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds >= 20230101
    AND     pay_status = '2'
) --套餐名称    --订单日期    --门店名称    --账单ID    --券模版id      --原价    --售价    --支付渠道    --会员id    --核销桌数    --实际收入    --核销券    --券名称    --桌台账单ID    --门店ID    --券编号    --券名称    --门店名称    --券码id    --原价    --售价    --账单ID    --支付渠道    --核销桌数    --实际收入    --核销券    --券名称    --以防万一，进店消费时，没有登陆会员    --确认会员就消费过一次且消费时间为当天    -- 如果历史消费过，标志0,新会员，标志1    --如果90天内消费过，标志0,未消费，标志1    --日期应该前一天
,bill_dy AS --抖音          
(
    SELECT  DISTINCT bill.ds
            ,template_name dish_name --套餐名称
            ,bill.busi_date --订单日期
            ,bill.store_name
            ,bill.pos_id
            ,template_id AS template_id --券模板id
            ,origin_price --原价
            ,price --售价
            ,b.channel channel --支付渠道
            ,bill.mbr_id
            ,bill.busi_table_cou --核销桌数
            ,bill.actual_bill_money --实际收入
            ,b.sum_quan --核销券
            ,b.coupon_name coupon_name --券名称
    FROM    bill
    INNER JOIN  (
                    SELECT  check_code --posID
                            ,template_name --券模板名
                            ,template_id --券模板ID
                            ,discount_price AS origin_price --原价
                            ,TO_CHAR(discount_price - verify_reduce_money) AS price --售价
                            ,'抖音' AS channel
                            ,coupon_name --券类型名称
                            ,COUNT(coupon_code) AS sum_quan ---核销量
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = '${bizdate}'
                    AND     REPLACE(SUBSTR(verifi_time,1,7),'-','') BETWEEN 202301 AND 202309
                    AND     activity_parent_type = '抖音'
                    GROUP BY check_code
                             ,template_name
                             ,template_id
                             ,discount_price
                             ,verify_reduce_money
                             ,coupon_name
                ) b
    ON      bill.pos_id = b.check_code
)
,bill_mt AS --美团          
(
    SELECT  DISTINCT bill.ds
            ,c.dish_name --套餐名称
            ,bill.busi_date --订单日期
            ,bill.store_name --门店名称
            ,bill.pos_id --账单ID
            ,b.dealId template_id --券模版id
            ,b.dealValue AS origin_price --原价
            ,b.dealPrice AS price --售价
            ,b.channel --支付渠道
            ,bill.mbr_id --会员id
            ,bill.busi_table_cou --核销桌数
            ,bill.actual_bill_money --实际收入
            ,b.sum_quan --核销券
            ,CASE   WHEN b.typee = '10' THEN '套餐券'
                    WHEN b.typee = '20' THEN '代金券'
                    WHEN b.typee = '30' THEN '券包券'
            END AS coupon_name --券名称
    FROM    bill
    INNER JOIN  (
                    SELECT  DISTINCT table_bill_id
                            ,SIZE(
                                 SPLIT(
                                       GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList")
                                 ,'},{')
                            ) AS sum_quan --核销券数量
                            ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee --券名称
                            ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId --券模版id
                            ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealPrice") AS dealPrice --售价
                            ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealValue") AS dealValue --原价
                            ,"美团" AS channel
                    FROM    udi.ods_pos_pro_pay_detail_df
                    WHERE   ds = '${bizdate}'
                    AND     dr = 'N'
                    AND     (
                                table_bill_id IS NOT NULL
                                AND     table_bill_id <> ''
                    )
                    AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
                ) b
    ON      bill.pos_id = b.table_bill_id
    LEFT JOIN   (
                    SELECT  DISTINCT dealId
                            ,dish_name
                    FROM    udi.ods_feishu_meituan_coupon_info_df
                    WHERE   ds = MAX_PT('udi.ods_feishu_meituan_coupon_info_df')
                ) c
    ON      b.dealId = c.dealId
)SELECT  DISTINCT pos_id
        ,channel
        ,dish_name
FROM    (
            SELECT  *
            FROM    bill_dy
            UNION ALL
            SELECT  *
            FROM    bill_mt
        ) bill_all
;

SELECT  *
FROM    alg_prd_dev.pos_activity_tmp_0914
WHERE   channel = '美团'
AND     dish_name IS NOT NULL
LIMIT   100
;

DROP TABLE alg_prd_dev.activity_name_group_tmp_0913
;

-- 1.综合优惠拆解：拆解形式同”优惠活动对考核桌数影响拆解“看板，美团抖音下钻至具体活动名称（同渠道营销看板活动名称字段）
CREATE TABLE alg_prd_dev.activity_name_group_tmp_0913
LIFECYCLE 1 AS
SELECT  activity_name_group 优惠组合
        ,COUNT(DISTINCT pos_id) 使用了该优惠帐单数
        ,SUM(weight * table_num_sub) 导致桌数下降占比
FROM    (
            SELECT  t1.pos_id
                    ,weight
                    ,(
                                table_num_assess_before - table_num_assess
                    ) AS table_num_sub
                    ,CONCAT_WS('&',COLLECT_SET(CONCAT(t1.channel,'_',t1.dish_name))) AS activity_name_group
            FROM    alg_prd_dev.pos_activity_tmp_0914 t1
            INNER JOIN  (
                            SELECT  busi_date
                                    ,store_code
                                    ,store_name
                                    ,activity_parent_type
                                    ,activity_type
                                    ,activity_name
                                    ,pos_id
                                    ,busi_table_cou --统计桌数
                                    ,table_num_assess_before --考核桌数_折算前
                                    ,table_num_assess --考核桌数
                                    ,CASE   WHEN total_reduce_money = 0 THEN 1
                                            WHEN total_reduce_money != 0 THEN (
                                                        reduce_money / total_reduce_money
                                            )
                                    END AS weight
                            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                            WHERE   ms BETWEEN 202301 AND 202309
                        ) t2
            ON      t1.pos_id = t2.pos_id
            GROUP BY t1.pos_id
                     ,weight
                     ,(
                                 table_num_assess_before - table_num_assess
                     )
        ) tt
GROUP BY activity_name_group
;

SELECT  *
FROM    alg_prd_dev.activity_name_group_tmp_0913
LIMIT   100
;

SELECT  COUNT(1)
FROM    alg_prd_dev.activity_name_group_tmp_0913
;

SELECT  activity_name
        ,COUNT(DISTINCT pos_id) pos_num
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms BETWEEN 202301 AND 202309
GROUP BY activity_name
ORDER BY pos_num DESC
;

-- 2.单优惠拆解：仅使用一种优惠的账单，各优惠导致考核桌数下降的占比
CREATE TABLE alg_prd_dev.activity_name_group_tmp_0914
LIFECYCLE 1 AS
SELECT  IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解') AS 拆解类型
        ,CONCAT_WS('&',activity_name_group) AS 优惠组合
        ,COUNT(DISTINCT pos_id) 使用了该优惠帐单数
        ,SUM(weight * table_num_sub) 导致桌数下降占比
FROM    (
            SELECT  t1.pos_id
                    ,weight
                    ,(
                                table_num_assess_before - table_num_assess
                    ) AS table_num_sub
                    ,COLLECT_SET(CONCAT(t1.channel,'_',t1.dish_name)) AS activity_name_group
            FROM    alg_prd_dev.pos_activity_tmp_0914 t1
            INNER JOIN  (
                            SELECT  busi_date
                                    ,store_code
                                    ,store_name
                                    ,activity_parent_type
                                    ,activity_type
                                    ,activity_name
                                    ,pos_id
                                    ,busi_table_cou --统计桌数
                                    ,table_num_assess_before --考核桌数_折算前
                                    ,table_num_assess --考核桌数
                                    ,CASE   WHEN total_reduce_money = 0 THEN 1
                                            WHEN total_reduce_money != 0 THEN (
                                                        reduce_money / total_reduce_money
                                            )
                                    END AS weight
                            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                            WHERE   ms BETWEEN 202301 AND 202309
                        ) t2
            ON      t1.pos_id = t2.pos_id
            GROUP BY t1.pos_id
                     ,weight
                     ,(
                                 table_num_assess_before - table_num_assess
                     )
        ) tt
GROUP BY activity_name_group
         ,IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解')
;
-- 3.组合优惠因素拆解：叠加使用多种优惠的账单，各优惠组合导致考核桌数下降的占比
