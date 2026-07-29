---11.18短信+算法策略明细
SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou---营业桌数
        ,SUM(b.share_table_num_assess) share_table_num_assess---考核桌数
        ,SUM(b.share_actual_bill_money) share_actual_bill_money---实收金额
        ,SUM(b.share_bill_origin_money) share_bill_origin_money---应收金额
        ,SUM(CASE    WHEN c.check_code = b.pos_id THEN b.share_actual_bill_money ELSE 0 END) hx_share_actual_bill_money---核销实收金额
        ,SUM(
            CASE    WHEN b.two_discount_type = '精准投放' AND b.three_discount_type = '会员运营部' THEN b.share_actual_bill_money ELSE 0 END
        ) jzyx_share_actual_bill_money---精准营销实收金额
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241115' ---人群包圈选日期
            AND     cdp_id IN (
'1008053',
'1008054'
                )
        ) a
LEFT JOIN   (
                SELECT  template_id
                        ,mbr_id
                        ,send_time
                        ,TO_CHAR(send_time,'yyyymmdd') AS ds
                        ,TO_CHAR(effective_start_time,'yyyymmdd') AS effective_start_time
                        ,TO_CHAR(effective_end_time,'yyyymmdd') AS effective_end_time
                        ,is_hx
                        ,check_code
                        ,verify_reduce_money
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20241115'---发券日期
                AND     template_id IN (
'h645341134874271744',
'h645227792443994112'
                )---券批次id
            ) c
ON      a.mbr_id = c.mbr_id
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-15' AND '2024-12-05'---消费日期
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id
union all 
SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou---营业桌数
        ,SUM(b.share_table_num_assess) share_table_num_assess---考核桌数
        ,SUM(b.share_actual_bill_money) share_actual_bill_money---实收金额
        ,SUM(b.share_bill_origin_money) share_bill_origin_money---应收金额
        ,SUM(CASE    WHEN c.check_code = b.pos_id THEN b.share_actual_bill_money ELSE 0 END) hx_share_actual_bill_money---核销实收金额
        ,SUM(
            CASE    WHEN b.two_discount_type = '精准投放' AND b.three_discount_type = '会员运营部' THEN b.share_actual_bill_money ELSE 0 END
        ) jzyx_share_actual_bill_money---精准营销实收金额
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241118' ---人群包圈选日期
            AND     cdp_id IN (
'1008044',
'1008052',
'1008056',
'1008058',
'1008059',
'1008062',
'1008063',
'1008064',
'1008065',
'1008066',
'1008067',
'1008075',
'1008077',
'1008083',
'1008084',
'1008085',
'1008086',
'1008090'
                )
        ) a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20241118'---发券日期
                AND     template_id IN (
'h645214123141267456',
'h646357680587157504',
'h645227893380378624',
'h646359554636193792',
'h645263047813066752',
'h646359888949575680',
'h645263148013948928',
'h645263248907902976',
'h645263366270541824',
'h646361330661883904',
'h646361540676431872',
'h646363122641686528',
'h645227792443994112',
'h646364364206870528',
'h646364518034759680',
'h645263047813066752',
'h645263148013948928',
'h646365254775021568'
                )---券批次id
            ) c
ON      a.mbr_id = c.mbr_id
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-18' AND '2024-12-05'---消费日期
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id
union all 
SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou---营业桌数
        ,SUM(b.share_table_num_assess) share_table_num_assess---考核桌数
        ,SUM(b.share_actual_bill_money) share_actual_bill_money---实收金额
        ,SUM(b.share_bill_origin_money) share_bill_origin_money---应收金额
        ,SUM(CASE    WHEN c.check_code = b.pos_id THEN b.share_actual_bill_money ELSE 0 END) hx_share_actual_bill_money---核销实收金额
        ,SUM(
            CASE    WHEN b.two_discount_type = '精准投放' AND b.three_discount_type = '会员运营部' THEN b.share_actual_bill_money ELSE 0 END
        ) jzyx_share_actual_bill_money---精准营销实收金额
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241119' ---人群包圈选日期
            AND     cdp_id IN (
'1008081',
'1008089'
                )
        ) a
LEFT JOIN   (
                SELECT  template_id
                        ,mbr_id
                        ,send_time
                        ,TO_CHAR(send_time,'yyyymmdd') AS ds
                        ,TO_CHAR(effective_start_time,'yyyymmdd') AS effective_start_time
                        ,TO_CHAR(effective_end_time,'yyyymmdd') AS effective_end_time
                        ,is_hx
                        ,check_code
                        ,verify_reduce_money
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20241119'---发券日期
                AND     template_id IN (
'h646363932254068736',
'h646365136296509440'
                )---券批次id
            ) c
ON      a.mbr_id = c.mbr_id
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-19' AND '2024-12-05'---消费日期
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id
;



---对照组
SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou
        ,SUM(b.share_table_num_assess) share_table_num_assess
        ,SUM(b.share_actual_bill_money) share_actual_bill_money
        ,SUM(b.share_bill_origin_money) share_bill_origin_money
        ,SUM(CASE    WHEN b.two_discount_type <> '未使用优惠' THEN b.share_actual_bill_money ELSE 0 END) yh_share_actual_bill_money
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241115' ---人群包圈选日期
            AND     cdp_id IN (
'1008055'
                )
        ) a
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-15' AND '2024-12-05'---消费日期，跟实验组一致
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id

union all 

SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou
        ,SUM(b.share_table_num_assess) share_table_num_assess
        ,SUM(b.share_actual_bill_money) share_actual_bill_money
        ,SUM(b.share_bill_origin_money) share_bill_origin_money
        ,SUM(CASE    WHEN b.two_discount_type <> '未使用优惠' THEN b.share_actual_bill_money ELSE 0 END) yh_share_actual_bill_money
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241118' ---人群包圈选日期
            AND     cdp_id IN ( 
'1008043',
'1008055',
'1008055',
'1008057',
'1008060',
'1008061',
'1008076',
'1008088',
'1008088',
'1008091',
                )
        ) a
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-18' AND '2024-12-05'---消费日期，跟实验组一致
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id

union all 

SELECT  a.cdp_id
        ,COUNT(DISTINCT a.mbr_id) AS send_mbr_num ---发送人数
        ,COUNT(DISTINCT b.mbr_id) AS cons_mbr_num ---发放后截止到昨天下单人数
        ,SUM(b.share_busi_table_cou) share_busi_table_cou
        ,SUM(b.share_table_num_assess) share_table_num_assess
        ,SUM(b.share_actual_bill_money) share_actual_bill_money
        ,SUM(b.share_bill_origin_money) share_bill_origin_money
        ,SUM(CASE    WHEN b.two_discount_type <> '未使用优惠' THEN b.share_actual_bill_money ELSE 0 END) yh_share_actual_bill_money
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241117' ---人群包圈选日期
            AND     cdp_id IN (
'1008076',
'1008091'
                )
        ) a
LEFT JOIN   (
                SELECT  pos_id
                        ,ms
                        ,mbr_id
                        ,busi_date
                        ,TO_CHAR(busi_date,'yyyymmdd') AS ds
                        ,two_discount_type
                        ,three_discount_type
                        ,SUM(share_busi_table_cou) share_busi_table_cou
                        ,SUM(share_table_num_assess) share_table_num_assess
                        ,SUM(share_bill_origin_money) share_bill_origin_money
                        ,SUM(share_actual_bill_money) share_actual_bill_money
                FROM    edw_prd.dwt_mbr_discount_money_detail_mi_analysis
                WHERE   ms >= '202411'
                AND     TO_DATE(busi_date) BETWEEN '2024-11-19' AND '2024-12-05'---消费日期，跟实验组一致
                GROUP BY pos_id
                         ,ms
                         ,mbr_id
                         ,busi_date
                         ,TO_CHAR(busi_date,'yyyymmdd')
                         ,two_discount_type
                         ,three_discount_type
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.cdp_id
;

--
SELECT  COUNT(1)
FROM    (
            SELECT  cdp_id
                    ,mbr_id -- 会员id
            FROM    udi.ods_cdp_segmentations_detail_di_analysis
            WHERE   ds = '20241118' ---人群包圈选日期
            AND     cdp_id IN (
'1008044',
'1008052',
'1008056',
'1008058',
'1008059',
'1008062',
'1008063',
'1008064',
'1008065',
'1008066',
'1008067',
'1008075',
'1008077',
'1008083',
'1008084',
'1008085',
'1008086',
'1008090'
                )
        ) a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20241118'---发券日期
                AND     template_id IN (
'h645214123141267456',
'h646357680587157504',
'h645227893380378624',
'h646359554636193792',
'h645263047813066752',
'h646359888949575680',
'h645263148013948928',
'h645263248907902976',
'h645263366270541824',
'h646361330661883904',
'h646361540676431872',
'h646363122641686528',
'h645227792443994112',
'h646364364206870528',
'h646364518034759680',
'h645263047813066752',
'h645263148013948928',
'h646365254775021568'
                )---券批次id
            ) c
ON      a.mbr_id = c.mbr_id and c.mbr_id is not NULL;

---
select * from cmdm.dim_pub_store_basic  
where ds=MAX_PT('cmdm.dim_pub_store_basic') and store_name='深圳六十二店';