-- 桌数统计范围：
-- ①有锅底账单，以锅底落单数量计算桌数，账单原始金额需大于等于50元；
-- ②无锅底账单，以账单数量计算桌数，账单原始金额需大于等于300元；
-- ③其中仅销售商品的账单不计算桌数，如仅售底料、零食、酒水饮料、文创周边产品等。
SELECT  main.store_code -- 门店编码
        ,main.store_name -- 门店名称
        ,main.busi_date -- 营业日期
        ,main.pos_id -- 账单id
        ,main.bill_no -- 账单编号
        ,main.bill_time -- 结账时间
        ,main.open_time -- 开台时间
        ,main.mbr_id -- 会员id
        ,main.bill_origin_money -- 原始金额
        ,main.actual_bill_money -- 实收金额
        ,main.busi_table_cou -- 统计桌数
        ,main.assess_table_cou table_num_assess_before -- 考核桌数_折算前
        ,main.table_num_assess -- 考核桌数
        ,coupon.activity_id -- 活动id
        ,coupon.activity_name -- 活动名称
        ,coupon.activity_type -- 自活动类型
        ,coupon.activity_parent_type -- 父活动类型
        ,coupon.verify_reduce_money -- 活动优惠金额
        ,SUM(NVL(coupon.verify_reduce_money,0)) OVER (PARTITION BY main.pos_id ) AS total_reduce_money -- 活动总优惠金额(美团_海底捞券_其他券)
        -- ,main.bill_origin_money - main.actual_bill_money AS total_reduce_money -- 活动总优惠金额(美团_海底捞券_其他券)
        ,'${month}' AS ms
FROM    (
            -- 门店本次消费情况
            SELECT  *
                    ,(
                                CASE   WHEN t_scope.discount_code IN (69,88)
                                            OR t_scope.discount_scope IN (100,88) THEN t_scope.assess_table_cou
                                        WHEN t_scope.discount_scope IN (80) THEN t_scope.assess_table_cou * 0.9
                                        WHEN t_scope.discount_scope IN (70) THEN t_scope.assess_table_cou * 0.7
                                        ELSE 0
                                END
                    ) AS table_num_assess -- 营业桌数(考核)
            FROM    (
                        SELECT  CASE    WHEN t_pos.is_empl_dining = '1'
                                            AND t_pos.is_ustu_discount != '1'
                                            AND t_pos.discount_rate <= 50 THEN 50
                                        WHEN t_pos.is_empl_dining = '1'
                                            AND t_pos.is_ustu_discount != '1'
                                            AND t_pos.discount_rate <= 80
                                            AND t_pos.discount_rate > 50 THEN 80
                                        WHEN t_pos.is_ustu_discount = '1'
                                            AND t_pos.discount_rate <= 69 THEN 69
                                        WHEN t_pos.is_ustu_discount = '1'
                                            AND t_pos.discount_rate <= 88
                                            AND t_pos.discount_rate > 69 THEN 88
                                        ELSE -1
                                END AS discount_code -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)
                                ,CASE   WHEN (
                                                    t_pos.is_ustu_discount != '1'
                                                        AND NVL(t_pos.rate,0) >= 1
                                        )
                                            OR (
                                                    t_pos.is_ustu_discount = '1'
                                                        AND t_pos.discount_rate IS NULL
                                        ) THEN 100
                                        WHEN t_pos.is_ustu_discount != '1'
                                            AND NVL(t_pos.rate,0) >= 0.88
                                            AND NVL(t_pos.rate,0) < 1 THEN 88
                                        WHEN t_pos.is_ustu_discount != '1'
                                            AND NVL(t_pos.rate,0) >= 0.8
                                            AND NVL(t_pos.rate,0) < 0.88 THEN 80
                                        WHEN t_pos.is_ustu_discount != '1'
                                            AND NVL(t_pos.rate,0) >= 0.7
                                            AND NVL(t_pos.rate,0) < 0.8 THEN 70
                                        WHEN t_pos.is_ustu_discount != '1'
                                            AND NVL(t_pos.rate,0) < 0.7 THEN 00
                                        ELSE NULL
                                END AS discount_scope -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)
                                ,*
                        FROM    (
                                    SELECT  * -- 账单id
                                            ,(
                                                        CASE   WHEN bill_origin_money >= 50
                                                                    AND bill_origin_money != NVL(goods_money,0) THEN CASE   WHEN bill_origin_money >= 300
                                                                            AND NVL(busi_table_cou,0) = 0 THEN 1
                                                                        ELSE NVL(busi_table_cou,0)
                                                                END
                                                                ELSE 0
                                                        END
                                            ) AS assess_table_cou -- 营业桌数(考核折合前)
                                            ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate -- 账单实际折扣率(实收金额/原始金额)
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   SUBSTR(ds,1,6) BETWEEN 202301 AND 202309
                                    AND     store_type = '大陆'
                                    AND     pay_status = '2'
                                ) t_pos
                    ) t_scope
        ) main
LEFT OUTER JOIN (
                    -- 营销中心券
                    SELECT  check_code -- 账单id
                            ,activity_id -- 活动id
                            ,remark AS activity_name -- 活动名称
                            ,activity_type -- 自活动类型
                            ,activity_parent_type -- 父活动类型
                            ,SUM(verify_reduce_money) AS verify_reduce_money -- 优惠金额
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') --AND     TO_CHAR(verifi_time,'yyyymmdd') BETWEEN TO_CHAR(DATEADD(TO_DATE('${month}','yyyymm'),-1,'dd'),'yyyymmdd') AND TO_CHAR(DATEADD(LASTDAY(TO_DATE('${month}','yyyymm')),1,'dd'),'yyyymmdd')
                    AND     check_code IS NOT NULL
                    GROUP BY check_code -- 账单id
                             ,activity_id -- 活动id
                             ,remark
                             ,activity_type -- 自活动类型
                             ,activity_parent_type -- 父活动类型
                    UNION -- 美团
                    SELECT  t1.check_code
                            ,'mt001' AS activity_id -- 活动id
                            ,'美团' AS activity_name -- 活动名称
                            ,'美团' AS activity_type -- 自活动类型
                            ,'美团' AS activity_parent_type -- 父活动类型
                            ,value - price AS reduce_money -- 优惠金额
                    FROM    (
                                SELECT  check_code
                                        ,SUM(price) AS price
                                FROM    (
                                            SELECT  table_bill_id AS check_code -- 账单id
                                                    ,CAST(price AS DOUBLE) AS price
                                            FROM    (
                                                        SELECT  table_bill_id -- 账单id
                                                                ,resp_msg
                                                        FROM    udi.ods_pos_pro_pay_detail_df
                                                        WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df')
                                                        AND     dr = 'N'
                                                        AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
                                                    ) T
                                            LATERAL VIEW EXPLODE(
                                                    SPLIT(
                                                          UDF_GET_JSON(resp_msg,'content_dealCouponList_couponBuyPrice')
                                                    ,',')
                                            ) T AS price
                                        ) main
                                GROUP BY check_code
                            ) T1
                    LEFT OUTER JOIN (
                                        SELECT  check_code
                                                ,SUM(value) AS value
                                        FROM    (
                                                    SELECT  table_bill_id AS check_code -- 账单id
                                                            ,CAST(value AS DOUBLE) AS value
                                                    FROM    (
                                                                SELECT  table_bill_id -- 账单id
                                                                        ,resp_msg
                                                                FROM    udi.ods_pos_pro_pay_detail_df
                                                                WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df')
                                                                AND     dr = 'N'
                                                                AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
                                                            ) T
                                                    LATERAL VIEW EXPLODE(
                                                            SPLIT(UDF_GET_JSON(resp_msg,'content_dealCouponList_couponAmount'),',')
                                                    ) T AS value
                                                ) main
                                        GROUP BY check_code
                                    ) T2
                    ON      T1.check_code = T2.check_code
                ) coupon
ON      main.pos_id = coupon.check_code
;
