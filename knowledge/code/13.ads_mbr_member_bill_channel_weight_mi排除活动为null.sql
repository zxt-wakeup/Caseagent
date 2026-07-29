--odps sql 
--********************************************************************--
--创建时间:2023-09-07 18:29:16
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

SELECT  *
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = 202308
AND     (
            activity_parent_type IS NULL
            OR      activity_type IS NULL
)
;

SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = 20230901
AND     check_code = '5D8FD31AB44EBB3D020040FEC3F24000' -- AND     (
--             activity_parent_type IS NULL
--             OR      activity_type IS NULL
-- )
;

SELECT  table_bill_id -- 账单id
        ,resp_msg
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df')
AND     table_bill_id = '5D8FD31AB44EBB3D020040FEC3F24000'
;

-- 桌数总数对数
SELECT  busi_date
        ,SUM(busi_table_cou) --统计桌数
        ,SUM(table_num_assess_before) --考核桌数_折算前
        ,SUM(table_num_assess) --考核桌数
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = '202308'
AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
GROUP BY busi_date
;

SELECT  busi_date
        ,SUM(busi_table_cou) --统计桌数
        ,SUM(table_num_assess_before) --考核桌数_折算前
        ,SUM(table_num_assess) --考核桌数
FROM    (
            SELECT  DISTINCT busi_date
                    ,pos_id
                    ,busi_table_cou
                    ,table_num_assess_before
                    ,table_num_assess
            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
            WHERE   ms = '202308'
            AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
        ) t
GROUP BY busi_date
;

SELECT  ds
        ,SUM(main.busi_table_cou) 统计桌数
        ,SUM(main.assess_table_cou) 考核桌数_折算前
        ,SUM(main.table_num_assess) 考核桌数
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
                                    WHERE   ds = 20230801
                                    AND     store_type = '大陆'
                                    AND     pay_status = '2'
                                ) t_pos
                    ) t_scope
        ) main
GROUP BY ds
;

SELECT  pos_id
        ,COUNT(DISTINCT activity_parent_type) cnt
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = '202308'
AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
GROUP BY pos_id
HAVING  cnt >= 2
;

SELECT  *
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = '202308'
AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
AND     pos_id = '5D9564E4D71BEF1A02CEA7FEE375C000'
;

SELECT  busi_date
        ,store_code
        ,store_name
        ,activity_parent_type
        ,activity_type
        ,activity_name
        ,pos_id
        ,(
                    busi_table_cou * weight
        ) AS busi_table_cou_weight --统计桌数_权重
        ,(
                    table_num_assess_before * weight
        ) table_num_assess_before_weight --考核桌数_折算前_权重
        ,(
                    table_num_assess * weight
        ) table_num_assess_weight --考核桌数_权重
FROM    (
            SELECT  *
                    ,(
                                reduce_money / total_reduce_money
                    ) AS weight
            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
            WHERE   ms = '202308'
            AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
            AND     pos_id = '5D9564E4D71BEF1A02CEA7FEE375C000'
        ) t
;

SELECT  adb_time
        ,SUM(busi_table_cou_weight) AS busi_table_cou_weight
        ,SUM(table_num_assess_before_weight) AS table_num_assess_before_weight
        ,SUM(table_num_assess_weight) AS table_num_assess_weight
FROM    uds_dev.ads_mbr_member_bill_channel_weight_mi
WHERE   ms = 202308
AND     SUBSTRING(adb_time,1,10) = '2023-08-01'
GROUP BY adb_time
;

SELECT  busi_date
        ,SUM(busi_table_cou_weight) AS busi_table_cou_weight
        ,SUM(table_num_assess_before_weight) AS table_num_assess_before_weight
        ,SUM(table_num_assess_weight) AS table_num_assess_weight
FROM    (
            SELECT  busi_date
                    ,store_code
                    ,store_name
                    ,activity_parent_type
                    ,activity_type
                    ,activity_name
                    ,pos_id
                    ,(
                                busi_table_cou * weight
                    ) AS busi_table_cou_weight --统计桌数_权重
                    ,(
                                table_num_assess_before * weight
                    ) table_num_assess_before_weight --考核桌数_折算前_权重
                    ,(
                                table_num_assess * weight
                    ) table_num_assess_weight --考核桌数_权重
            FROM    (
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
                        WHERE   ms = '202308'
                        AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
                    ) t
        ) t
GROUP BY busi_date
;

SELECT  *
FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
WHERE   ms = '202308'
AND     SUBSTRING(busi_date,1,10) = '2023-08-01'
AND     activity_parent_type IS NULL
AND     store_name = '三亚四店'
AND     pos_id = '5D974FDBBFFF958902CEA7FECED88000'
;

SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = 20230801
AND     pos_id = '5D974FDBBFFF958902CEA7FECED88000'
;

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
                                    WHERE   ds = '20230801'
                                    AND     store_type = '大陆'
                                    AND     pay_status = '2'
                                    AND     pos_id = '5D974FDBBFFF958902CEA7FECED88000'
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
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     check_code IS NOT NULL
                    GROUP BY check_code -- 账单id
                             ,activity_id -- 活动id
                             ,remark
                             ,activity_type -- 自活动类型
                             ,activity_parent_type -- 父活动类型
                ) coupon
ON      main.pos_id = coupon.check_code
;

SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND     check_code = '5D974FDBBFFF958902CEA7FECED88000'
;

SELECT  TO_CHAR(DATEADD(TO_DATE('${month}','yyyymm'),-1,'dd'),'yyyymmdd')
        ,TO_CHAR(DATEADD(LASTDAY(TO_DATE('${month}','yyyymm')),1,'dd'),'yyyymmdd')
;

SELECT  TO_CHAR(DATEADD(LASTDAY(TO_DATE('${month}','yyyymm')),1,'dd'),'yyyymmdd')
;