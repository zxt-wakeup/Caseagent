
DROP TABLE IF EXISTS uat.tmp_wl_1024
;

CREATE TABLE IF NOT EXISTS uat.tmp_wl_1024
LIFECYCLE 1 AS
SELECT  bill.store_name AS 门店名称
        ,remark AS 活动名
        ,activity_parent_type AS 活动分类
        ,SUM(coupon_num) AS 核销券数
        ,SUM(verify_reduce_money) AS 优惠金额
        ,main.mbr_id
        ,IF(rep.total_bill_nums > 0,'Y','N') 复购用户
        ,IF(main.mbr_id IS NOT NULL,'Y','N') 核销用户
FROM    (
            SELECT  check_code
                    ,mbr_id
                    ,verify_reduce_money
                    ,activity_parent_type
                    ,remark
                    ,COUNT(couponcode) AS coupon_num
            FROM    (
                        -- 全量的券
                        SELECT  check_code -- 账单编号
                                ,mbr_id
                                ,CAST(verify_reduce_money AS DOUBLE) verify_reduce_money
                                ,activity_parent_type
                                ,remark
                                ,coupon_code couponcode
                        FROM    edw_prd.dwd_mbr_new_coupon_record_df
                        WHERE   ds = '20231015'
                        AND     TO_CHAR(verifi_time,'yyyymmdd') BETWEEN '20230928' AND '20231015'
                        AND     hx_shop_id IN (
                                    SELECT  activity_type AS hx_shop_id
                                    FROM    uds_dev.c_xiao_dou_20230930
                                    WHERE   ds = '20230929'
                                ) 
                        AND     remark IN (
                                    SELECT  activity_name
                                    FROM    uds_dev.c_xiao_dou_20230930
                                    WHERE   ds = '19700101'
                                ) 
                        UNION
                        SELECT  t1.pos_id AS check_code -- 账单编号
                                ,t1.mbr_id
                                ,t3.reduce_money AS verify_reduce_money
                                ,'美团' AS activity_parent_type
                                ,t2.dealid AS remark
                                ,couponcode
                        FROM    (
                                    SELECT  pos_id
                                            ,mbr_id
                                            ,bill_time
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   ds BETWEEN '20230928' AND '20231015'
                                    AND     pay_status = '2'
                                    AND     store_type = '大陆'
                                    AND     store_name IN (
                                                SELECT  activity_name AS store_name
                                                FROM    uds_dev.c_xiao_dou_20230930
                                                WHERE   ds = '20230929'
                                            ) 
                                ) t1
                        INNER JOIN  (
                                        SELECT  DISTINCT '美团' AS activity_name -- 活动名称
                                                ,dealid
                                                ,table_bill_id AS check_code
                                                ,couponcode
                                        FROM    udi.ods_pos_pro_pay_detail_df_mid
                                        WHERE   ds = '20231015'
                                        AND     dealid IN ('853498395','853501247','853501312','890325860','890814926','890849140','898465908','898496185','900036631','901641624','904102467','906317829','908881421','908901589')
                                    ) t2
                        ON      t1.pos_id = t2.check_code
                        INNER JOIN  (
                                        SELECT  pos_id AS check_code
                                                ,reduce_money
                                        FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                                        WHERE   ms BETWEEN '202309' AND '202310'
                                    ) AS t3
                        ON      t2.check_code = t3.check_code
                    ) temp
            GROUP BY check_code
                     ,mbr_id
                     ,verify_reduce_money
                     ,activity_parent_type
                     ,remark
        ) main
INNER JOIN  (
                -- 门店消费
                SELECT  pos_id -- 账单id
                        ,actual_bill_money -- 账单实收
                        ,bill_origin_money -- 账单原始金额
                        ,busi_table_cou -- 统计桌数
                        ,bill_time
                        ,store_name
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= '20230928' -- 选取对应的账单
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
                                WHERE   ds BETWEEN '20230927' AND '20231015'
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
                                        WHERE   ds BETWEEN '20230927' AND '20231015'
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
         ,activity_parent_type
         ,remark
         ,rep.mbr_id
         ,main.mbr_id
         ,rep.total_bill_nums
;


-- 校验

SELECT  COUNT(DISTINCT IF(复购用户 = 'Y',mbr_id,NULL)) 复购会员数
        ,COUNT(DISTINCT IF(核销用户 = 'Y',mbr_id,NULL)) 核销会员数
FROM    uat.tmp_wl_1024
;


-- SELECT  *
-- FROM    uat.tmp_wl_1024
-- ;


SELECT  COUNT(1)
FROM    uds.ads_mbr_coupon_record_di
WHERE   ds = '20231025'
AND     adb_time = '20231025'
AND     remark LIKE '%翻台率%'
AND     remark NOT LIKE '%低翻台率%'
AND     is_hx = '已核销'
AND     remark LIKE '%私域%'