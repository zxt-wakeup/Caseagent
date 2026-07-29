-- 账单编号	券id	券ID描述	渠道	核销日期	账单金额	账单原始金额	账单应付款	折让金额	现金券金额	使用消费券金额	
-- 折扣金额	菜品金额	免单金额	赠卡金额	赠菜金额	抹零金额	积分抵现金额	优惠金额	退菜金额	服务费	商品收入	应收金额	实付金额	
-- 会员ID	是否会员	账单使用此券数量	核销当日前3个月内是否有堂食消费	核销当日前6个月内是否有堂食消费	核销当日前12个月内是否有堂食消费
DROP TABLE IF EXISTS alg_prd_dev.weekday_lunch_detail_0912
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.weekday_lunch_detail_0912
LIFECYCLE 1 AS
SELECT  pos_id 账单编号
        ,template_id 券id
        ,channel 渠道
        ,IF(coupon.check_code IS NOT NULL,'抖音','美团') AS 渠道1
        ,verifi_time 核销日期
        ,bill_money 账单金额
        ,bill_origin_money 账单原始金额
        ,account_money 账单应付款
        ,allowance_money 折让金额
        ,coupon_money 现金券金额
        ,coupon_use_money 使用消费券金额
        ,discount_money 折扣金额
        ,dish_money 菜品金额
        ,free_charge_money 免单金额
        ,gift_card_money 赠卡金额
        ,gift_dish_money 赠菜金额
        ,ignore_money 抹零金额
        ,points_money 积分抵现金额
        ,reduce_money 优惠金额
        ,retreat_dish_money 退菜金额
        ,service_money 服务费
        ,goods_money 商品收入
        ,receivable_money 应收金额
        ,actual_bill_money 实付金额
        ,pos.mbr_id 会员ID
        ,IF(pos.mbr_id IS NULL OR pos.mbr_id = '','否','是') 是否会员
        ,coupon_num 账单使用此券数量
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 90 THEN '是'
                ELSE '否'
        END 核销当日前3个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 180 THEN '是'
                ELSE '否'
        END 核销当日前6个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 365 THEN '是'
                ELSE '否'
        END 核销当日前12个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,first_bill_time) = 0 THEN '是'
                ELSE '否'
        END 是否为首次消费
        ,pos.ds
FROM    edw_prd.dwd_trd_pos_bill_di pos
INNER JOIN   (
                SELECT  check_code
                        ,template_id
                        ,benefit_name
                        ,'抖音' channel
                        ,verifi_time
                        ,COUNT(DISTINCT coupon_code) coupon_num
                FROM    edw_prd.dwd_mbr_coupon_record_df
                WHERE   ds = '20230831'
                AND     is_hx = 'Y'
                AND     template_id IN ('h459437582400946176','h459427886983819264','h472464238722277376','h485456701115301888','h459438644184809472','h459427887025762304','h472464238764220416','h485456701165633536','h465187686568304640','h475359992842428416','h487316300122836992','h465187686610247680','h475359992888565760','h487316300177362944')
                GROUP BY check_code
                         ,template_id
                         ,benefit_name
                         ,verifi_time
                UNION
                SELECT  DISTINCT table_bill_id AS check_code
                        ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS template_id --券模版id
                        ,IF(GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") = 845295577,'捞起快乐工作日午市四人餐','捞起快乐工作日午市双人餐') benefit_name --券名称
                        ,"美团" AS channel
                        ,NULL verifi_time
                        ,SIZE(
                             SPLIT(
                                   GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList")
                             ,'},{')
                        ) AS coupon_num --核销券数量
                FROM    udi.ods_pos_pro_pay_detail_df
                WHERE   ds = '20230831'
                AND     dr = 'N'
                AND     (
                            table_bill_id IS NOT NULL
                            AND     table_bill_id <> ''
                )
                AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IN ('845295577','845154654')
            ) coupon
ON      pos.pos_id = coupon.check_code
LEFT JOIN   (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,last_bill_time
                        ,first_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   SUBSTR(ds,1,6) BETWEEN 202306 AND 202308 --ds >= '${start}'
                --AND     ds <= '${end}'
            ) mbr_bill
ON      pos.ds = mbr_bill.ds
AND     pos.mbr_id = mbr_bill.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,last_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   SUBSTR(ds,1,6) BETWEEN 202306 AND 202308 -- OR      ds = TO_CHAR(DATE_ADD(TO_DATE(CONCAT('${month}','01'),'yyyymmdd'),-1),'yyyymmdd')
            ) mbr_bill_1
ON      pos.ds = TO_CHAR(DATE_ADD(TO_DATE(mbr_bill_1.ds,'yyyymmdd'),1),'yyyymmdd')
AND     pos.mbr_id = mbr_bill_1.mbr_id
WHERE   pos.ds BETWEEN '20230625' AND '20230831' --pos.ds >= '${start}'
--AND     pos.ds <= '${end}'
;

SELECT  COUNT(*)
FROM    alg_prd_dev.weekday_lunch_detail_0912
;

SELECT  *
FROM    alg_prd_dev.weekday_lunch_detail_0912
;
