--odps sql 
--********************************************************************--
--创建时间:2023-09-18 15:47:00
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;
-- 营销中心

SELECT  check_code AS pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        -- ,'营销中心发券' AS child_discount_type -- 子活动类型
        ,CASE    when ( activity_type LIKE '%新人%' OR activity_type LIKE '%生日%' OR activity_type LIKE '%升级%' OR activity_type LIKE '%常客%' OR activity_type LIKE '%转赠%' ) THEN '会员权益'
                 WHEN activity_type LIKE '%私域%' THEN '私域活动'
                 WHEN activity_type LIKE '%抖音%' THEN '抖音'
                 WHEN activity_type LIKE '%商城兑换%' THEN '捞币兑换' 
                 ELSE '其他' 
         END AS child_discount_type
        ,remark AS activity_name    -- 活动名称
        ,activity_type AS person_activity_type    -- 自定义活动类型
-- ,SUM(verify_reduce_money) AS discount_money -- 优惠金额
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND     check_code IS NOT NULL
GROUP BY remark
         ,check_code
         ,activity_type
;

SELECT  CASE    when ( activity_type LIKE '%新人%' OR activity_type LIKE '%生日%' OR activity_type LIKE '%升级%' OR activity_type LIKE '%常客%' OR activity_type LIKE '%转赠%' ) THEN '会员权益'
                WHEN activity_type LIKE '%私域%' THEN '私域活动'
                WHEN activity_type LIKE '%抖音%' THEN '抖音'
                WHEN activity_type LIKE '%商城兑换%' THEN '捞币兑换' 
                ELSE '其他' 
        END AS child_discount_type
        ,CASE    WHEN activity_type LIKE '%抖音%' AND remark LIKE '%代金%' THEN '抖音-代金券'
                 WHEN activity_type LIKE '%抖音%' THEN '抖音-套餐' 
                 ELSE activity_type 
         END AS person_activity_type    -- ,remark
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND     check_code IS NOT NULL
GROUP BY CASE    when ( activity_type LIKE '%新人%' OR activity_type LIKE '%生日%' OR activity_type LIKE '%升级%' OR activity_type LIKE '%常客%' OR activity_type LIKE '%转赠%' ) THEN '会员权益'
                 WHEN activity_type LIKE '%私域%' THEN '私域活动'
                 WHEN activity_type LIKE '%抖音%' THEN '抖音'
                 WHEN activity_type LIKE '%商城兑换%' THEN '捞币兑换' 
                 ELSE '其他' 
         END
         ,CASE    WHEN activity_type LIKE '%抖音%' AND remark LIKE '%代金%' THEN '抖音-代金券'
                  WHEN activity_type LIKE '%抖音%' THEN '抖音-套餐' 
                  ELSE activity_type 
          END    --  ,remark
;

SELECT  check_code AS pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,'营销中心发券' AS child_discount_type    -- 子活动类型
        ,remark AS activity_name    -- 活动名称
        ,activity_type AS person_activity_type    -- 自定义活动类型
        ,SUM(verify_reduce_money) AS discount_money    -- 优惠金额
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND     check_code IS NOT NULL
GROUP BY remark
         ,check_code
         ,activity_type
;

SELECT  check_code AS pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,CASE    when ( activity_type LIKE '%新人%' OR activity_type LIKE '%生日%' OR activity_type LIKE '%升级%' OR activity_type LIKE '%常客%' OR activity_type LIKE '%转赠%' ) THEN '会员权益'
                 WHEN activity_type LIKE '%私域%' THEN '私域活动'
                 WHEN activity_type LIKE '%抖音%' THEN '抖音'
                 WHEN activity_type LIKE '%商城兑换%' THEN '捞币兑换' 
                 ELSE '其他' 
         END AS child_discount_type    -- 子活动类型
        ,remark AS activity_name    -- 活动名称
        ,CASE    WHEN activity_type LIKE '%抖音%' AND remark LIKE '%代金%' THEN '抖音-代金券'
                 WHEN activity_type LIKE '%抖音%' THEN '抖音-套餐' 
                 ELSE activity_type 
         END AS person_activity_type    -- 自定义活动类型
        ,SUM(verify_reduce_money) AS discount_money    -- 优惠金额
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND     check_code IS NOT NULL
GROUP BY remark
         ,check_code
         ,CASE    when ( activity_type LIKE '%新人%' OR activity_type LIKE '%生日%' OR activity_type LIKE '%升级%' OR activity_type LIKE '%常客%' OR activity_type LIKE '%转赠%' ) THEN '会员权益'
                  WHEN activity_type LIKE '%私域%' THEN '私域活动'
                  WHEN activity_type LIKE '%抖音%' THEN '抖音'
                  WHEN activity_type LIKE '%商城兑换%' THEN '捞币兑换' 
                  ELSE '其他' 
          END
         ,CASE    WHEN activity_type LIKE '%抖音%' AND remark LIKE '%代金%' THEN '抖音-代金券'
                  WHEN activity_type LIKE '%抖音%' THEN '抖音-套餐' 
                  ELSE activity_type 
          END
;
-- 支付宝

SELECT  pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,'支付宝折扣' AS child_discount_type    -- 子活动类型
        ,NULL AS activity_name    -- 活动名称
        ,NULL AS person_activity_type    -- 自定义活动类型
        ,NVL(colg_stu_discount_ti,0) AS discount_money    -- 优惠金额
FROM    edw_prd.dws_trd_bill_discount_detail_di
WHERE   SUBSTR(ds,1,6) = '${month}'
AND     NVL(colg_stu_discount_ti,0) != 0
;

SELECT  *
        ,CASE    WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 50 THEN 50
                 WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 80 AND t_pos.discount_rate > 50 THEN 80
                 WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 69 THEN 69
                 WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 88 AND t_pos.discount_rate > 69 THEN 88 
                 ELSE -1 
         END AS discount_code    -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)
FROM    edw_prd.dws_trd_bill_discount_detail_di
WHERE   SUBSTR(ds,1,6) = '${month}'
AND     NVL(colg_stu_discount_ti,0) != 0
LIMIT   100
;
-- 美团

SELECT  table_bill_id AS pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,'美团' AS child_discount_type    -- 子活动类型
        ,dish_name AS activity_name    -- 活动名称
        ,CASE    WHEN typee = '10' THEN '套餐券'
                 WHEN typee = '20' THEN '代金券'
                 WHEN typee = '30' THEN '券包券' 
         END AS person_activity_type    -- 自定义活动类型
        ,sum(dealValue - dealPrice) reduce_money    -- 优惠金额
FROM    (
            SELECT  table_bill_id
                    ,dealCouponAmountDetailList_new
                    ,dealCouponList_new
            FROM    (
                        SELECT  table_bill_id
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT(
                                                resp_msg
                                                ,"$.content.dealCouponAmountDetailList"
                                            )
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponAmountDetailList
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList")
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponList
                        FROM    udi.ods_pos_pro_pay_detail_df
                        WHERE   ds = '${bizdate}'
                        AND     dr = 'N'
                        and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
                    --AND     table_bill_id = '5E4061BA0419667A0F4E9751EDCC3000'
                    ) t1
            LATERAL VIEW EXPLODE(dealCouponAmountDetailList) t2 AS dealCouponAmountDetailList_new
            LATERAL VIEW EXPLODE(dealCouponList) t3 AS dealCouponList_new
        ) t
LATERAL VIEW JSON_TUPLE(dealCouponAmountDetailList_new,'type') t1 AS typee
LATERAL VIEW JSON_TUPLE(dealCouponList_new,'dealId','dealPrice','dealValue') t2 AS dealID,dealPrice,dealValue
LEFT JOIN (
              SELECT  DISTINCT dealId
                      ,dish_name
              FROM    udi.ods_feishu_meituan_coupon_info_df
              WHERE   ds = MAX_PT('udi.ods_feishu_meituan_coupon_info_df')
          ) c
ON      t2.dealId = c.dealId
WHERE   typee = '30'
GROUP BY table_bill_id
         ,dish_name
         ,CASE    WHEN typee = '10' THEN '套餐券'
                  WHEN typee = '20' THEN '代金券'
                  WHEN typee = '30' THEN '券包券' 
          END
;
-- 结果校验

SELECT  parent_discount_type
        ,child_discount_type
        ,person_activity_type
FROM    uds_dev.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
GROUP BY parent_discount_type
         ,child_discount_type
         ,person_activity_type
ORDER BY parent_discount_type
         ,child_discount_type
         ,person_activity_type
;

SELECT  child_discount_type
        ,sum(discount_money)
FROM    uds_dev.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
GROUP BY child_discount_type
ORDER BY child_discount_type DESC
;

SELECT  child_discount_type
        ,sum(discount_money)
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
GROUP BY child_discount_type
ORDER BY child_discount_type DESC
;

SELECT  SUM(total_reduce_money)
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = 202309
AND     activity_parent_type = '美团'
;
-- 对数

SELECT  sum(discount_money)
FROM    uds_dev.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
;

SELECT  sum(discount_money)
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
;
-- 排除美团及其他
-- 其他_美团

SELECT  t1.pos_id
        ,t1.temp1 - NVL(t2.discount_money,0) AS discount_money    -- 优惠金额
FROM    (
            SELECT  pos_id
                    ,NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) AS temp1
            FROM    edw_prd.dws_trd_bill_discount_detail_di
            WHERE   SUBSTR(ds,1,6) = '${month}'
            AND     NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) != 0
        ) t1
LEFT OUTER JOIN (
                    SELECT  check_code AS pos_id
                            ,SUM(verify_reduce_money) AS discount_money    -- 优惠金额
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     check_code IS NOT NULL
                    GROUP BY check_code
                ) t2
ON      t1.pos_id = t2.pos_id
WHERE   t1.temp1 - NVL(t2.discount_money,0) != 0
;

SELECT  pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,'美团' AS child_discount_type    -- 子活动类型
        ,NULL AS activity_name    -- 活动名称
        ,NULL person_activity_type    -- 自定义活动类型
        ,SUM(total_reduce_money) reduce_money    -- 优惠金额
FROM    udi_dev.ods_pos_pro_pay_detail_df_mid
WHERE   ms = '${month}'
GROUP BY pos_id
;

SELECT      --旧(多) left join 新(少):关联上的为美团 关联不上的为其他
FROM    (
            SELECT  t1.pos_id
                    ,t1.temp1 - NVL(t2.discount_money,0) AS discount_money    -- 优惠金额
            FROM    (
                        SELECT  pos_id
                                ,NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) AS temp1
                        FROM    edw_prd.dws_trd_bill_discount_detail_di
                        WHERE   SUBSTR(ds,1,6) = '${month}'
                        AND     NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) != 0
                    ) t1
            LEFT OUTER JOIN (
                                SELECT  check_code AS pos_id
                                        ,SUM(verify_reduce_money) AS discount_money    -- 优惠金额
                                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                                AND     check_code IS NOT NULL
                                GROUP BY check_code
                            ) t2
            ON      t1.pos_id = t2.pos_id
            WHERE   t1.temp1 - NVL(t2.discount_money,0) != 0
        ) t1    --美团及其他
LEFT JOIN (
              SELECT  table_bill_id
                      ,dish_name
                      ,person_activity_type
                      ,reduce_money    -- 优惠金额
              FROM    (
                          SELECT  table_bill_id
                                  ,dealid
                                  ,CASE    WHEN dealtype = '1' THEN '套餐券'
                                           WHEN dealtype = '2' THEN '代金券'
                                           WHEN dealtype = '3' THEN '券包券' 
                                   END AS person_activity_type    -- 自定义活动类型
                                  ,SUM(dealValue - dealPrice) reduce_money    -- 优惠金额
                          FROM    udi_dev.ods_pos_pro_pay_detail_df_mid
                          WHERE   ds = '${month}'
                          GROUP BY table_bill_id
                                   ,dealid
                                   ,CASE    WHEN dealtype = '1' THEN '套餐券'
                                            WHEN dealtype = '2' THEN '代金券'
                                            WHEN dealtype = '3' THEN '券包券' 
                                    END
                      ) a
              LEFT JOIN (
                            SELECT  DISTINCT dealId
                                    ,dish_name
                            FROM    udi.ods_feishu_meituan_coupon_info_df
                            WHERE   ds = MAX_PT('udi.ods_feishu_meituan_coupon_info_df')
                        ) b
              ON      a.dealId = b.dealId
          ) t2    --美团
ON      t1.pos_id = t2.pos_id
;

SELECT  pos_id
        ,'公司行为优惠' AS parent_discount_type    -- 父优惠类型
        ,'其他' AS child_discount_type    -- 子活动类型
        ,NULL AS activity_name    -- 活动名称
        ,NULL AS person_activity_type    -- 自定义活动类型
        ,NVL(discount_money,0) AS discount_money    -- 优惠金额
FROM    (
            SELECT  t1.pos_id
                    ,t1.temp1 - NVL(t2.discount_money,0) AS discount_money    -- 优惠金额
            FROM    (
                        SELECT  pos_id
                                ,NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) AS temp1
                        FROM    edw_prd.dws_trd_bill_discount_detail_di
                        WHERE   SUBSTR(ds,1,6) = '${month}'
                        AND     NVL(coupon_discount_ti,0) - NVL(hicard_discount_ti,0) != 0
                    ) t1
            LEFT OUTER JOIN (
                                SELECT  check_code AS pos_id
                                        ,SUM(verify_reduce_money) AS discount_money    -- 优惠金额
                                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                                AND     check_code IS NOT NULL
                                GROUP BY check_code
                            ) t2
            ON      t1.pos_id = t2.pos_id
            WHERE   t1.temp1 - NVL(t2.discount_money,0) != 0
        ) t1
LEFT JOIN (
              SELECT  DISTINCT table_bill_id
              FROM    udi_dev.ods_pos_pro_pay_detail_df_mid
              WHERE   ds = '${month}'
          ) t2
ON      t1.pos_id = t2.table_bill_id
WHERE   t2.table_bill_id IS NULL
;



