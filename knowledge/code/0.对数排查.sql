SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   SUBSTR(ds,1,6) = '202306'
AND     pos_id = '5C80A6A328F550E6020040FF73734000'
;

-- 核销表
SELECT  *
FROM    edw_prd.dwd_mbr_coupon_record_df
WHERE   ds = '${bizdate}'
AND     TO_CHAR(verifi_time,'yyyymmdd') >= '${start}'
AND     TO_CHAR(verifi_time,'yyyymmdd') <= '${end}'
AND     check_code = '5C80A6A328F550E6020040FF73734000'
;

SELECT  pos.*
        ,coupon.*
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20230607'
        ) pos
LEFT JOIN   (
                SELECT  check_code
                        ,template_id
                        ,coupon_name
                FROM    edw_prd.dwd_mbr_coupon_record_df
                WHERE   ds = '${bizdate}'
                AND     TO_CHAR(verifi_time,'yyyymmdd') >= '${start}'
                AND     TO_CHAR(verifi_time,'yyyymmdd') <= '${end}'
                AND     template_id = 'h451832768153841664'
            ) coupon
ON      pos.pos_id = coupon.check_code
;

-- 海外会员登陆对数
SELECT  store_name
        ,COUNT(CASE WHEN mbr_id IS NOT NULL AND mbr_id != '' THEN pos_id ELSE NULL END) AS mbr_bill_nums -- 会员消费账单数
        ,SUM(CASE WHEN mbr_id IS NOT NULL AND mbr_id != '' THEN busi_table_cou ELSE 0 END) AS mbr_table_nums -- 会员消费桌数  
        ,COUNT(DISTINCT CASE WHEN mbr_id IS NOT NULL AND mbr_id != '' THEN mbr_id ELSE NULL END) AS mbr_person_nums -- 会员消费人数 
        ,SUM(CASE WHEN mbr_id IS NOT NULL AND mbr_id != '' THEN bill_origin_money ELSE 0 END) AS bill_origin_money -- 会员原始收入  
        ,SUM(CASE WHEN mbr_id IS NOT NULL AND mbr_id != '' THEN actual_bill_money ELSE 0 END) AS actual_bill_money -- 会员实际收入  
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = 20230817
AND     store_type = '非大陆'
AND     !(
            discount_rate <= 50
            AND     is_empl_dining = 1
)
AND     !(
            discount_rate > 50
            AND     discount_rate <= 80
            AND     is_empl_dining = 1
)
GROUP BY store_name
;
