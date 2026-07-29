--odps sql 
--********************************************************************--
--创建时间:2023-09-21 19:27:58
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

SELECT  busi_date
        ,store_code
        ,store_name
        ,'大学生' activity_parent_type
        ,CASE   WHEN is_ustu_discount = '1'
                    AND discount_rate <= 69 THEN 69
                WHEN is_ustu_discount = '1'
                    AND discount_rate <= 88
                    AND discount_rate > 69 THEN 88
                ELSE NULL
        END activity_type
        ,NULL activity_name
        ,pos_id
        ,busi_table_cou --统计桌数
        ,main.assess_table_cou table_num_assess_before -- 考核桌数_折算前
        ,table_num_assess --考核桌数
        ,1 AS weight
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
                                    WHERE   SUBSTR(ds,1,6) = '${month}'
                                    AND     store_type = '大陆'
                                    AND     pay_status = '2'
                                ) t_pos
                    ) t_scope
        ) main
RIGHT OUTER JOIN(
                    -- 支付宝
                    SELECT  pos_id check_code -- 账单id
                            ,NVL(colg_stu_discount_ti,0) AS discount_money -- 优惠金额
                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                    WHERE   SUBSTR(ds,1,6) = '${month}'
                    AND     NVL(colg_stu_discount_ti,0) != 0
                ) coupon
ON      main.pos_id = coupon.check_code
;

-- 理解
WITH t1 AS 
(
SELECT  busi_date
        ,store_code
        ,store_name
        ,'大学生' activity_parent_type
        ,CASE   WHEN is_ustu_discount = '1'
                    AND discount_rate <= 69 THEN 69
                WHEN is_ustu_discount = '1'
                    AND discount_rate <= 88
                    AND discount_rate > 69 THEN 88
                ELSE NULL
        END activity_type
        ,NULL activity_name
        ,pos_id
        ,busi_table_cou
        ,main.assess_table_cou table_num_assess_before
        ,table_num_assess
        ,1 AS weight
FROM    (
            SELECT  *
                    ,(
                                CASE   WHEN t_scope.discount_code IN (69,88)
                                            OR t_scope.discount_scope IN (100,88) THEN t_scope.assess_table_cou
                                        WHEN t_scope.discount_scope IN (80) THEN t_scope.assess_table_cou * 0.9
                                        WHEN t_scope.discount_scope IN (70) THEN t_scope.assess_table_cou * 0.7
                                        ELSE 0
                                END
                    ) AS table_num_assess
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
                                END AS discount_code
                                ,CASE   WHEN (
                                                    t_pos.is_ustu_discount != '1'
                                                        AND NVL(t_pos.rate,0) >= 1
                                        )
                                            OR (
                                                    t_pos.is_ustu_discount = '1'
                                                        AND t_pos.discount_rate IS NULL
                                        ) THEN 100
                                END AS discount_scope
                                ,*
                        FROM    (
                                    SELECT  *
                                            ,(
                                                        CASE   WHEN bill_origin_money >= 50
                                                                    AND bill_origin_money != NVL(goods_money,0) THEN CASE   WHEN bill_origin_money >= 300
                                                                            AND NVL(busi_table_cou,0) = 0 THEN 1
                                                                        ELSE NVL(busi_table_cou,0)
                                                                END
                                                                ELSE 0
                                                        END
                                            ) AS assess_table_cou
                                            ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   SUBSTR(ds,1,6) = '${month}'
                                    AND     store_type = '大陆'
                                    AND     pay_status = '2'
                                ) t_pos
                    ) t_scope
        ) main
WHERE   is_ustu_discount = '1'
) --统计桌数    -- 考核桌数_折算前    --考核桌数    -- 营业桌数(考核)    -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)    -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)    -- 账单id    -- 营业桌数(考核折合前)    -- 账单实际折扣率(实收金额/原始金额)
-- 门店本次消费情况
SELECT  activity_parent_type
        ,SUM(busi_table_cou) 统计桌数
        ,SUM(table_num_assess_before) 经营桌数
        ,SUM(table_num_assess) 考核桌数
FROM    t1
GROUP BY activity_parent_type
;

-- 对数目标
SELECT  SUM(discount_money) 优惠金额
        ,SUM(busi_table_num) 营业桌数
        ,SUM(assess_table_num) 考核桌数
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
AND     child_discount_type LIKE '%大学生支付宝折扣%'
;

-- 改逻辑
WITH tmp1 AS 
(
    SELECT  main.adb_time busi_date
            ,main.store_code
            ,assess.store_name
            ,main.activity_parent_type
            ,main.activity_type
            ,NULL activity_name
            ,assess.buss_table_num_total_mainland AS busi_table_num
            ,assess.buss_table_assess AS assess_table_num
    FROM    (
                SELECT  TO_CHAR(bill.busi_date,'yyyymmdd') AS adb_time
                        ,bill.store_code
                        ,discount.parent_discount_type
                        ,CASE   WHEN (
                                            discount.child_discount_type = '支付宝渠道合并'
                                                AND bill.discount_code IN (69,88)
                                ) THEN '大学生支付宝折扣'
                                WHEN discount.child_discount_type = '支付宝渠道合并' THEN '支付宝-其他'
                                ELSE discount.child_discount_type
                        END AS activity_parent_type
                        ,discount.activity_name
                        ,CASE   WHEN (
                                            discount.child_discount_type = '支付宝渠道合并'
                                                AND bill.discount_code IN (69)
                                ) THEN '69折'
                                WHEN (
                                            discount.child_discount_type = '支付宝渠道合并'
                                                AND bill.discount_code IN (88)
                                ) THEN '88折'
                                WHEN discount.child_discount_type = '支付宝渠道合并' THEN NULL
                                ELSE discount.person_activity_type
                        END AS activity_type
                        ,bill.assess_table_cou
                        ,bill.table_num_assess
                FROM    (
                            SELECT  DISTINCT t_scope.pos_id
                                    ,t_scope.assess_table_cou
                                    ,t_scope.store_code
                                    ,t_scope.busi_date
                                    ,t_scope.discount_code
                                    ,(
                                                CASE   WHEN t_scope.discount_code IN (69,88)
                                                            OR t_scope.discount_scope IN (100,88) THEN t_scope.assess_table_cou
                                                        WHEN t_scope.discount_scope IN (80) THEN t_scope.assess_table_cou * 0.9
                                                        WHEN t_scope.discount_scope IN (70) THEN t_scope.assess_table_cou * 0.7
                                                        ELSE 0
                                                END
                                    ) AS table_num_assess
                                    ,t_scope.total_discount_ti
                            FROM    (
                                        SELECT  pos_id
                                                ,CASE   WHEN t_pos.is_empl_dining = '1'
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
                                                END AS discount_code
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
                                                END AS discount_scope
                                                ,t_pos.assess_table_cou
                                                ,t_pos.store_code
                                                ,t_pos.busi_date
                                                ,t_pos.total_discount_ti
                                        FROM    (
                                                    SELECT  pos_id
                                                            ,(
                                                                        CASE   WHEN bill_origin_money >= 50
                                                                                    AND bill_origin_money != NVL(goods_money,0) THEN CASE   WHEN bill_origin_money >= 300
                                                                                            AND NVL(busi_table_cou,0) = 0 THEN 1
                                                                                        ELSE NVL(busi_table_cou,0)
                                                                                END
                                                                                ELSE 0
                                                                        END
                                                            ) AS assess_table_cou
                                                            ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate
                                                            ,is_ustu_discount
                                                            ,is_empl_dining
                                                            ,discount_rate
                                                            ,store_code
                                                            ,busi_date
                                                            ,bill_origin_money - actual_bill_money AS total_discount_ti
                                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                                    WHERE   SUBSTR(ds,1,6) = '${month}'
                                                    AND     store_type = '大陆'
                                                    AND     pay_status = '2'
                                                ) t_pos
                                    ) t_scope
                        ) bill
                LEFT OUTER JOIN (
                                    SELECT  pos_id
                                            ,'公司行为优惠' AS parent_discount_type
                                            ,'支付宝渠道合并' AS child_discount_type
                                            ,NULL AS activity_name
                                            ,NULL AS person_activity_type
                                            ,NVL(colg_stu_discount_ti,0) AS discount_money
                                    FROM    edw_prd.dws_trd_bill_discount_detail_di
                                    WHERE   SUBSTR(ds,1,6) = '${month}'
                                    AND     NVL(colg_stu_discount_ti,0) != 0
                                ) discount
                ON      bill.pos_id = discount.pos_id
            ) main
    LEFT OUTER JOIN (
                        SELECT  store_code
                                ,store_name
                                ,adb_time
                                ,buss_table_assess
                                ,buss_table_num_total_mainland
                        FROM    edw_prd.dwt_trd_assess_daily_report_mi
                        WHERE   ms = '${month}'
                    ) assess
    ON      main.store_code = assess.store_code
    AND     main.adb_time = assess.adb_time
) -- 业务时间    -- 门店编码    -- 门店名称    -- 父类型    -- 子类型    --活动名称    -- 营业桌数    -- 考核桌数            -- 业务时间    -- 门店编码    -- 父优惠类型    -- 子优惠类型    -- 活动名称    -- 自定义活动类型    -- 营业桌数    -- 考核桌数    -- 账单id    -- 营业桌数    -- 营业桌数(考核)    -- 优惠总金额    -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)    -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)    -- 营业桌数(考核折合前)    -- 账单id    -- 营业桌数(考核折合前)    -- 账单实际折扣率(实收金额/原始金额)    -- 优惠总金额    -- 父优惠类型    -- 子活动类型    -- 活动名称    -- 自定义活动类型    -- 优惠金额    -- 考核营业桌数    -- 营业桌数折算前
-- ,main.discount_money -- 优惠金额
-- ,main.discount_contribute_table_num -- 贡献桌数
-- ,SUM(discount.discount_money) AS discount_money -- 优惠金额
-- ,SUM(discount.discount_money / bill.total_discount_ti * (bill.assess_table_cou - bill.table_num_assess)) AS discount_contribute_table_num -- 优惠贡献(桌数)
-- GROUP BY TO_CHAR(bill.busi_date,'yyyymmdd') -- 业务时间
--          ,bill.store_code -- 门店编码
--          ,bill.discount_code
--          ,discount.parent_discount_type -- 父优惠类型
--          ,discount.child_discount_type -- 子优惠类型
--          ,discount.activity_name -- 活动名称
--          ,discount.person_activity_type
SELECT  SUM(busi_table_num) AS busi_table_num -- 营业桌数
        ,SUM(assess_table_num) AS assess_table_num -- 考核桌数   
FROM    tmp1
;

