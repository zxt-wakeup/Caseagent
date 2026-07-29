CREATE TABLE tmp_channel_3h_1114
LIFECYCLE 1 AS
SELECT  UUID() AS data_id -- 数据id
        ,TO_DATE(main.ds,'yyyymmdd') AS data_time -- 数据时间
        ,main.ds AS adb_time -- 业务时间
        ,main.store_code -- 门店编码
        ,main.store_name -- 门店名称
        ,(
                    CASE   WHEN new.mbr_id IS NULL
                                AND main.mbr_id IS NOT NULL THEN '新会员'
                            WHEN main.mbr_id IS NULL THEN '未登录'
                            ELSE '老会员'
                    END
        ) AS mbr_type -- 会员类型
        ,(
                    CASE   WHEN rep.total_mbr_counts = 1 THEN '首次消费'
                            WHEN main.mbr_id IS NULL THEN '未登录'
                            ELSE '复购消费'
                    END
        ) AS bill_counts -- 消费次数
        ,IF(DATEADD(main.open_time,-3,'HH') <= coupon.send_time,'3h内消费','3h外消费') AS bill_time_type
        ,(
                    CASE   WHEN (
                                        main.mbr_id = ''
                                            OR main.mbr_id IS NULL
                            ) THEN '未登录'
                            WHEN main.is_stu = 'Y' THEN '大学生'
                            WHEN meituan.pos_id IS NOT NULL THEN '美团'
                            WHEN coupon.activity_parent_type = '私域' THEN '私域'
                            WHEN coupon.activity_parent_type = '会员权益' THEN '会员权益'
                            WHEN coupon.activity_parent_type = '抖音' THEN '抖音'
                            WHEN coupon.activity_parent_type = '商城兑换' THEN '商城兑换'
                            WHEN coupon.activity_parent_type = '嗨捞卡' THEN '嗨捞卡'
                            WHEN coupon.check_code IS NOT NULL THEN '线下营销'
                            ELSE '线下流量'
                    END
        ) AS bill_type -- 消费渠道
        ,SUM(main.busi_table_cou) AS total_busi_table -- 营业桌数
        ,GETDATE() AS etl_time
FROM    (
            -- 统计剔除员工餐销售桌数
            SELECT  store_name -- 门店编码
                    ,store_code
                    ,mbr_id -- 会员id
                    ,busi_table_cou -- 统计桌数
                    ,pos_id
                    ,ds
                    ,open_time -- 开台时间
                    ,(
                                CASE   WHEN is_ustu_discount = 1
                                            AND discount_rate IN (69,88) THEN 'Y'
                                        ELSE 'N'
                                END
                    ) AS is_stu -- 是大学生
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= 20230801
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     (
                        is_empl_dining = 0
                        OR      discount_rate > 80
            )
            AND     busi_table_cou > 0
        ) main
LEFT OUTER JOIN (
                    -- 判断是否是新会员
                    SELECT  mbr_id
                    FROM    edw_prd.dws_mbr_store_bill_mi
                    WHERE   MS < 202308
                    GROUP BY mbr_id
                ) new
ON      main.mbr_id = new.mbr_id
LEFT OUTER JOIN (
                    SELECT  check_code -- 券码
                            ,activity_parent_type -- 业务方类型
                            ,send_time -- 券领取时间
                    FROM    (
                                SELECT  check_code -- 账单
                                        ,ROW_NUMBER() OVER (PARTITION BY check_code ORDER BY CAST(verify_reduce_money AS DOUBLE) DESC ) AS rn
                                        ,activity_parent_type -- 业务方类型
                                        ,send_time -- 券领取时间
                                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                                AND     check_code IS NOT NULL
                            ) temp
                    WHERE   rn = 1
                ) coupon
ON      main.pos_id = coupon.check_code
LEFT OUTER JOIN (
                    SELECT  t1.table_bill_id AS pos_id -- 使用了美团券的账单
                    FROM    (
                                SELECT  table_bill_id
                                        ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS tempalte_id --券模版id
                                FROM    udi.ods_pos_pro_pay_detail_df
                                WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df')
                                AND     dr = 'N'
                            ) t1
                    INNER JOIN  (
                                    SELECT  dealId AS tempalte_id
                                    FROM    udi.ods_feishu_meituan_coupon_info_df
                                    WHERE   ds = MAX_PT('udi.ods_feishu_meituan_coupon_info_df')
                                ) t2
                    ON      t1.tempalte_id = t2.tempalte_id
                    GROUP BY t1.table_bill_id
                ) meituan
ON      main.pos_id = meituan.pos_id
LEFT OUTER JOIN (
                    SELECT  temp.ds
                            ,mbr_id
                            ,COUNT(DISTINCT main.pos_id) AS total_mbr_counts -- 总消费次数
                    FROM    (
                                -- 统计剔除员工餐销售桌数
                                SELECT  pos_id
                                        ,ds
                                        ,mbr_id
                                        ,'A' AS tag
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds >= 20230801
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                                AND     (
                                            is_empl_dining = 0
                                            OR      discount_rate > 80
                                )
                                AND     busi_table_cou > 0
                                AND     mbr_id IS NOT NULL
                                AND     mbr_id != ''
                            ) main
                    LEFT OUTER JOIN (
                                        SELECT  ds
                                                ,'A' AS tag
                                        FROM    edw_prd.dwd_trd_pos_bill_di
                                        WHERE   ds >= 20230801
                                        GROUP BY ds
                                    ) temp
                    ON      main.tag = temp.tag
                    WHERE   temp.ds >= main.ds
                    GROUP BY temp.ds
                             ,mbr_id
                ) rep
ON      main.ds = rep.ds
AND     main.mbr_id = rep.mbr_id
GROUP BY TO_DATE(main.ds,'yyyymmdd')
         ,main.ds
         ,main.store_code
         ,main.store_name
         ,(
                     CASE   WHEN new.mbr_id IS NULL
                                 AND main.mbr_id IS NOT NULL THEN '新会员'
                             WHEN main.mbr_id IS NULL THEN '未登录'
                             ELSE '老会员'
                     END
         )
         ,(
                     CASE   WHEN rep.total_mbr_counts = 1 THEN '首次消费'
                             WHEN main.mbr_id IS NULL THEN '未登录'
                             ELSE '复购消费'
                     END
         )
         ,IF(DATEADD(main.open_time,-3,'HH') <= coupon.send_time,'3h内消费','3h外消费')
         ,(
                     CASE   WHEN (
                                         main.mbr_id = ''
                                             OR main.mbr_id IS NULL
                             ) THEN '未登录'
                             WHEN main.is_stu = 'Y' THEN '大学生'
                             WHEN meituan.pos_id IS NOT NULL THEN '美团'
                             WHEN coupon.activity_parent_type = '私域' THEN '私域'
                             WHEN coupon.activity_parent_type = '会员权益' THEN '会员权益'
                             WHEN coupon.activity_parent_type = '抖音' THEN '抖音'
                             WHEN coupon.activity_parent_type = '商城兑换' THEN '商城兑换'
                             WHEN coupon.activity_parent_type = '嗨捞卡' THEN '嗨捞卡'
                             WHEN coupon.check_code IS NOT NULL THEN '线下营销'
                             ELSE '线下流量'
                     END
         )
;



-- 3h权重桌数
CREATE TABLE alg_prd_dev.tmp_channel_3h_1114
LIFECYCLE 1 AS
SELECT  busi_date
        ,store_code
        ,store_name
        ,IF(DATEADD(main.open_time,-3,'HH') <= coupon.send_time,'3h内消费','3h外消费') AS time_3h_type
        ,main.activity_parent_type
        ,activity_type
        ,activity_name
        ,SUM(busi_table_cou * weight) AS busi_table_cou_weight --统计桌数_权重
        ,SUM(table_num_assess_before * weight) table_num_assess_before_weight --考核桌数_折算前_权重
        ,SUM(table_num_assess * weight) table_num_assess_weight --考核桌数_权重
FROM    (
            SELECT  busi_date
                    ,store_code
                    ,store_name
                    ,activity_parent_type
                    ,activity_type
                    ,activity_name
                    ,pos_id
                    ,open_time
                    ,busi_table_cou --统计桌数
                    ,table_num_assess_before --考核桌数_折算前
                    ,table_num_assess --考核桌数
                    ,CASE   WHEN total_reduce_money = 0 THEN 1
                            WHEN total_reduce_money != 0 THEN (
                                        reduce_money / total_reduce_money
                            )
                    END AS weight
            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
            WHERE   ms >= 202308
        ) main
LEFT OUTER JOIN (
                    SELECT  check_code -- 账单
                            ,activity_parent_type -- 业务方类型
                            ,send_time -- 券领取时间
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     check_code IS NOT NULL
                ) coupon
ON      main.pos_id = coupon.check_code
AND     main.activity_parent_type = coupon.activity_parent_type
GROUP BY busi_date
         ,store_code
         ,store_name
         ,IF(DATEADD(main.open_time,-3,'HH') <= coupon.send_time,'3h内消费','3h外消费')
         ,main.activity_parent_type
         ,activity_type
         ,activity_name
;

SELECT COUNT(1) from alg_prd_dev.tmp_channel_3h_1114;

SELECT * FROM alg_prd_dev.tmp_channel_3h_1114;