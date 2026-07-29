-- 财务专题>分析报表>收入类>门店打折优惠明细表 ads_trd_store_discount_mi
SELECT  SUM(coupon_all_amount_ti)
FROM    uds.ads_trd_store_discount_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
UNION ALL
SELECT  SUM(discount_money)
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
;

SELECT  store_name
        ,SUM(coupon_all_amount_ti)
FROM    uds.ads_trd_store_discount_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
GROUP BY store_name
ORDER BY store_name
;

-- 会员专题>会员数据分析体系>会员优惠拆分 ads_mbr_discount_money_detail_mi
SELECT  store_name
        ,SUM(discount_money)
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
GROUP BY store_name
ORDER BY store_name
;

-- 上海六店 明细对数
SELECT  *
FROM    uds.ads_trd_store_discount_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
;

SELECT  *
FROM    edw_prd.dws_trd_store_discount_detail_di
WHERE   ds = '20230801'
AND     store_name IN ('上海六店')
;

SELECT  SUM(
--优惠前营业收入(含税)【账单原始金额】-营业收入(含税)【账单应付款-现金券金额-积分抵现-赠卡金额】
NVL(bill_origin_money,0) - NVL(actual_bill_money,0)) AS total_discount --优惠总金额(含税)
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = '20230801' --账单支付状态为已支付
AND     pay_status = '2'
AND     store_name = '上海六店'
;

-- 会员优惠
SELECT  parent_discount_type
        ,activity_name
        ,SUM(discount_money)
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
GROUP BY parent_discount_type
         ,activity_name
;

SELECT  parent_discount_type
        ,activity_name
        ,discount_money
        ,COUNT(1) AS cnt
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
GROUP BY parent_discount_type
         ,activity_name
         ,discount_money
HAVING  cnt > 1
;

SELECT  discount_money
        ,COUNT(1) AS cnt
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
GROUP BY discount_money
HAVING  cnt > 1
;

SELECT  *
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = '202308'
AND     adb_time = '20230801'
AND     store_name IN ('上海六店')
AND     discount_money IN (7.0,20.0)
;

SELECT  SUM(bill_origin_money - actual_bill_money) AS total_discount_ti -- 优惠总金额
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = '20230801'
AND     store_type = '大陆'
AND     pay_status = '2'
AND     store_name = '上海六店'
;

SELECT  SUM(bill_origin_money - actual_bill_money) AS total_discount_ti -- 优惠总金额
        ,SUM(discount_money) --区分活动优惠总金额
FROM    (
            SELECT  pos_id
                    ,bill_origin_money
                    ,actual_bill_money
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20230801'
            AND     store_type = '大陆'
            AND     pay_status = '2'
            AND     store_name = '上海六店'
        ) bill
LEFT OUTER JOIN (
                    SELECT  pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'积分抵现金额' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(points_money_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(points_money_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'员工餐折扣' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(staff_discount_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(staff_discount_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'支付宝折扣' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(colg_stu_discount_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(colg_stu_discount_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'嗨卡优惠' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(hicard_discount_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(hicard_discount_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'门店行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'免单金额' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(free_charge_money_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(free_charge_money_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'门店行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'抹零金额' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(ignore_money_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(ignore_money_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'门店行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'赠卡金额' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(gift_card_money_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(gift_card_money_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'门店行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'赠菜金额' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(gift_dish_money_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(gift_dish_money_ti,0) != 0
                    UNION
                    SELECT  pos_id
                            ,'门店行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'其他折扣' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,NVL(other_discount_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(other_discount_ti,0) != 0
                    UNION
                    SELECT  check_code AS pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'营销中心发券' AS child_discount_type -- 子活动类型
                            ,remark AS activity_name -- 活动名称
                            ,activity_type AS person_activity_type -- 自定义活动类型
                            ,SUM(verify_reduce_money) AS discount_money -- 优惠金额
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     check_code IS NOT NULL
                    GROUP BY remark
                             ,check_code
                             ,activity_type
                    UNION
                    SELECT  t1.pos_id
                            ,'公司行为优惠' AS parent_discount_type -- 父优惠类型
                            ,'其他_美团' AS child_discount_type -- 子活动类型
                            ,NULL AS activity_name -- 活动名称
                            ,NULL AS person_activity_type -- 自定义活动类型
                            ,t1.temp1 - NVL(t2.discount_money,0) AS discount_money -- 优惠金额
                    FROM    (
                                SELECT  pos_id
                                        ,NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) AS temp1
                                FROM    edw_prd.dws_trd_bill_discount_detail_di
                                WHERE   SUBSTR(ds,1,6) = '${month}'
                                AND     NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) != 0
                            ) t1
                    LEFT OUTER JOIN (
                                        SELECT  check_code AS pos_id
                                                ,SUM(verify_reduce_money) AS discount_money -- 优惠金额
                                        FROM    edw_prd.dwd_mbr_new_coupon_record_df
                                        WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                                        AND     check_code IS NOT NULL
                                        GROUP BY check_code
                                    ) t2
                    ON      t1.pos_id = t2.pos_id
                    WHERE   t1.temp1 - NVL(t2.discount_money,0) != 0
                ) discount
ON      bill.pos_id = discount.pos_id
;

SELECT  SUM(total_discount_ti)
        ,SUM(store_behavior_ti) + SUM(corporate_behavior_ti) + sum(coupon_discount_ti)
        ,SUM(store_behavior_ti)
        ,SUM(free_charge_money_ti + ignore_money_ti + gift_card_money_ti + gift_dish_money_ti + other_discount_ti) AS 门店行为优惠小计
        ,SUM(corporate_behavior_ti)
        ,SUM(points_money_ti + staff_discount_ti + colg_stu_discount_ti + coupon_discount_ti) AS 公司行为优惠小计
FROM    edw_prd.dws_trd_bill_discount_detail_di
WHERE   ds = '20230801'
AND     store_name = '上海六店'
;


select points_money_ti , staff_discount_ti , colg_stu_discount_ti , coupon_discount_ti ,hicard_discount_ti ,set_meal_discount_ti , marketing_discount_ti
FROM    edw_prd.dws_trd_bill_discount_detail_di
WHERE   ds = '20230801'
AND     store_name = '上海六店'
;



select *
FROM    edw_prd.dws_trd_bill_discount_detail_di
WHERE   ds = '20230801'
AND     store_name = '上海六店'
;