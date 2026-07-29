    DROP TABLE IF EXISTS qifeng_0619
    ;

    CREATE TABLE qifeng_0619
    LIFECYCLE 1 AS
    SELECT  CONCAT('A',t1.mbr_id) 会员ID
            ,t1.mbr_mobile 手机号
            ,t1.mbr_level_name 会员等级
            ,t1.mbr_status_name 会员状态
            ,t1.birthday 生日
            ,t6.bill_time 最近1次消费时间
            ,CASE   WHEN t2.mbr_id IS NOT NULL THEN '领取升级礼'
                    ELSE '未领取升级礼'
            END AS ctype1
            ,CASE   WHEN t3.mbr_id IS NOT NULL THEN '核销升级礼'
                    ELSE '未核销升级礼'
            END AS ctype2
            ,CASE   WHEN t4.mbr_id IS NOT NULL THEN '领取生日礼'
                    ELSE '未领取生日礼'
            END AS ctype4
            ,CASE   WHEN t5.mbr_id IS NOT NULL THEN '核销生日礼'
                    ELSE '未核销生日礼'
            END AS ctype5
    FROM    (
                SELECT  mbr_id
                        ,mbr_mobile
                        ,mbr_level_name
                        ,mbr_status_name
                        ,TO_CHAR(birthday_solar,'yyyy-mm-dd') AS birthday
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                AND     mbr_status_name = '有效'
                AND     TO_CHAR(birthday_solar,'mm-dd') BETWEEN '10-09' AND '10-15'
            ) t1
    LEFT JOIN   (
                    SELECT  DISTINCT mbr_id
                    FROM    (
                                SELECT  *
                                        ,ROW_NUMBER() OVER (PARTITION BY coupon_code ORDER BY ds DESC ) AS rn
                                FROM    uds.ads_mbr_coupon_record_di
                                WHERE   ds > 0
                                AND     remark IN ('2023.10银海升级礼','2023.10金海升级礼','2023.10黑海升级礼')
                            ) a
                    WHERE   rn = 1
                ) t2
    ON      t1.mbr_id = t2.mbr_id
    LEFT JOIN   (
                    SELECT  DISTINCT mbr_id
                    FROM    (
                                SELECT  *
                                        ,ROW_NUMBER() OVER (PARTITION BY coupon_code ORDER BY ds DESC ) AS rn
                                FROM    uds.ads_mbr_coupon_record_di
                                WHERE   ds > 0
                                AND     remark IN ('2023.10银海升级礼','2023.10金海升级礼','2023.10黑海升级礼')
                                AND     is_hx = '已核销'
                            ) a
                    WHERE   rn = 1
                ) t3
    ON      t1.mbr_id = t3.mbr_id
    LEFT JOIN   (
                    SELECT  DISTINCT mbr_id
                    FROM    (
                                SELECT  *
                                        ,ROW_NUMBER() OVER (PARTITION BY coupon_code ORDER BY ds DESC ) AS rn
                                FROM    uds.ads_mbr_coupon_record_di
                                WHERE   ds > 0
                                AND     remark = '2023.10生日礼'
                            ) a
                    WHERE   rn = 1
                ) t4
    ON      t1.mbr_id = t4.mbr_id
    LEFT JOIN   (
                    SELECT  DISTINCT mbr_id
                    FROM    (
                                SELECT  *
                                        ,ROW_NUMBER() OVER (PARTITION BY coupon_code ORDER BY ds DESC ) AS rn
                                FROM    uds.ads_mbr_coupon_record_di
                                WHERE   ds > 0
                                AND     remark = '2023.10生日礼'
                                AND     is_hx = '已核销'
                            ) a
                    WHERE   rn = 1
                ) t5
    ON      t1.mbr_id = t5.mbr_id
    LEFT JOIN   (
                    SELECT  mbr_id
                            ,MAX(bill_time) AS bill_time
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds > 0
                    AND     store_type = '大陆'
                    AND     pay_status = 2
                    AND     mbr_id IS NOT NULL
                    GROUP BY mbr_id
                ) t6
    ON      t1.mbr_id = t6.mbr_id
    ;

    SELECT  COUNT(*)
    FROM    qifeng_0619
    ;

    SELECT  *
    FROM    alg_prd_dev.qifeng_0619
    ;
