SELECT  '汇总' AS 活动类型
        ,bill.store_name AS 门店名称
        ,NVL(COUNT(main.check_code),0) AS 核销订单数  
        ,NVL(SUM(bill.bill_origin_money),0) AS 核销原始收入
        ,NVL(SUM(bill.actual_bill_money),0) AS 核销应收收入
        ,NVL(SUM(rep.total_bill_nums),0) AS 复购订单数
        ,NVL(SUM(rep.repeat_bill_origin_money),0) AS 复购原始收入
        ,NVL(SUM(rep.repeat_actual_bill_money),0) AS 复购应收收入
        ,NVL(COUNT(DISTINCT CASE 
                            WHEN rep.total_bill_nums > 0 THEN main.mbr_id
                            ELSE NULL
                         END),0)  AS 复购用户数
        ,NVL(COUNT(DISTINCT main.mbr_id),0) AS 核销用户数
FROM(
    SELECT check_code
            ,MAX(mbr_id) AS mbr_id
    FROM(
        -- 全量的券
        SELECT  check_code -- 账单编号
                ,mbr_id
        FROM    edw_prd.dwd_mbr_new_coupon_record_df
        WHERE   ds = '20231015'
        -- AND     TO_CHAR(send_time,'yyyymmdd') >= '20230101' -- 只选取创建时间在20230101之后发的券
        AND TO_CHAR(verifi_time,'yyyymmdd') BETWEEN  '20230928' and '20231015'
            AND hx_shop_id IN(
                SELECT activity_type AS hx_shop_id
                FROM uds_dev.c_xiao_dou_20230930 
                WHERE ds = '20230929'
            )
            AND remark IN(
                SELECT activity_name
                FROM uds_dev.c_xiao_dou_20230930 
                WHERE ds = '19700101'
            )
        UNION 
        SELECT t1.pos_id AS check_code -- 账单编号
                ,t1.mbr_id
        FROM(
            SELECT pos_id
                    ,mbr_id
                    ,bill_time
            FROM edw_prd.dwd_trd_pos_bill_di
            WHERE ds BETWEEN  '20230928' and '20231015'
                AND pay_status = '2'
                AND store_type = '大陆'
                AND store_name IN (
                    SELECT activity_name AS store_name
                    FROM uds_dev.c_xiao_dou_20230930 
                    WHERE ds = '20230929'
                )
        )t1
        INNER JOIN(
            SELECT '美团' AS activity_name -- 活动名称
                    ,table_bill_id AS check_code
            FROM udi.ods_pos_pro_pay_detail_df_mid 
            WHERE ds = '20231015'
                AND dealid IN('853498395','853501247','853501312','890325860','890814926','890849140','898465908','898496185','900036631','901641624','904102467','906317829','908881421','908901589')
            GROUP BY table_bill_id
            -- UNION 
            -- SELECT '支付宝' AS activity_name
            --         ,table_bill_id AS check_code
            -- FROM udi.ods_pos_pro_coupon_log_df
            -- WHERE ds = MAX_PT('udi.ods_pos_pro_coupon_log_df')
            -- AND dr = 'N'
            -- AND name IN ('6.9折折扣券','9.90元特价券','8.8折折扣券')
            -- GROUP BY table_bill_id
        )t2
        ON t1.pos_id = t2.check_code 
    )temp
    GROUP BY check_code      
) main
INNER JOIN (
                    -- 门店消费
                    SELECT  pos_id -- 账单id
                            ,actual_bill_money -- 账单实收
                            ,bill_origin_money -- 账单原始金额
                            ,busi_table_cou -- 统计桌数
                            ,bill_time
                            ,store_name
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds BETWEEN  '20230928' and '20231015' -- 选取对应的账单
                ) bill
ON      main.check_code = bill.pos_id
LEFT OUTER JOIN (
                    SELECT  t1.pos_id
                            ,t1.mbr_id
                            ,t1.bill_time
                            ,t1.actual_bill_money -- 订单实收金额
                            ,t1.bill_origin_money -- 订单原始金额
                            ,t1.busi_table_cou -- 统计桌数
                            ,COUNT(t2.pos_id) AS total_bill_nums -- 消费订单数
                            ,SUM(t2.actual_bill_money) AS repeat_actual_bill_money -- 复购应收收入
                            ,SUM(t2.bill_origin_money) AS repeat_bill_origin_money -- 复购原始收入
                            ,SUM(t2.busi_table_cou) AS repeat_busi_table_cou -- 复购桌数
                    FROM    (
                                SELECT  pos_id
                                        ,mbr_id
                                        ,bill_time
                                        ,actual_bill_money -- 订单实收金额
                                        ,bill_origin_money -- 订单原始金额
                                        ,busi_table_cou -- 统计桌数
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds BETWEEN  '20230927' and '20231015'
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                            ) t1
                    LEFT OUTER JOIN (
                                        SELECT  pos_id
                                                ,mbr_id
                                                ,bill_time
                                                ,actual_bill_money -- 订单实收金额
                                                ,bill_origin_money -- 订单原始金额
                                                ,busi_table_cou -- 统计桌数
                                        FROM    edw_prd.dwd_trd_pos_bill_di
                                        WHERE   ds BETWEEN  '20230927' and '20231015'
                                        AND     pay_status = '2'
                                        AND     store_type = '大陆'
                                    ) t2
                    ON      t1.mbr_id = t2.mbr_id
                    WHERE   t2.pos_id != t1.pos_id
                    AND     t2.bill_time > t1.bill_time
                    AND     t2.bill_time <= DATEADD(t1.bill_time,30,'dd')
                    GROUP BY t1.pos_id
                             ,t1.mbr_id
                             ,t1.bill_time
                             ,t1.actual_bill_money -- 订单实收金额
                             ,t1.bill_origin_money -- 订单原始金额
                             ,t1.busi_table_cou -- 统计桌数
                ) rep
ON      main.check_code = rep.pos_id
GROUP BY bill.store_name
;