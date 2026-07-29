SELECT  NVL(t2.activity_name,t1.dealid) AS activity_name -- 活动名称
        ,CAST(SUM(couponAmount - couponBuyPrice) AS DOUBLE) AS discount_money
FROM    (
            SELECT  dealid --券模版id
                    ,dealprice --售价
                    ,dealvalue --原价
            FROM    udi.ods_pos_pro_pay_detail_df_mid
            WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df_mid')
        ) t1
LEFT OUTER JOIN (
                    SELECT  template_id AS dealid
                            ,MAX(goods_name) AS activity_name
                    FROM    udi.src_feishu_meituan_coupon_info_df
                    WHERE   ds = MAX_PT('udi.src_feishu_meituan_coupon_info_df')
                    GROUP BY template_id
                ) t2
ON      t1.dealid = t2.dealid
GROUP BY NVL(t2.activity_name,t1.dealid)
;

SELECT  *
FROM    (
            SELECT  pos_id
                    ,dealid --券模版id
                    ,dealprice --售价
                    ,dealvalue --原价
                    ,couponcode
                    ,COUNT(1) OVER (PARTITION BY pos_id,dealid ) cnt1
            FROM    (
                        SELECT  DISTINCT table_bill_id AS pos_id
                                ,dealid --券模版id
                                ,couponcode
                                ,dealprice --售价
                                ,dealvalue --原价
                        FROM    udi.ods_pos_pro_pay_detail_df_mid
                        WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df_mid')
                    ) t
        ) t
WHERE   cnt1 > 1
ORDER BY pos_id,dealid
;

SELECT  *
FROM    (

                        SELECT *,
                            
                               COUNT(1) OVER (PARTITION BY table_bill_id ) cnt
                        FROM udi.ods_pos_pro_coupon_log_df 
                        -- 获取最新分区的全量数据
                        WHERE ds = MAX_PT('udi.ods_pos_pro_coupon_log_df')
                            --未删除的有效数据
                            AND dr = 'N'
                            --限制为大学生支付宝优惠券
                            AND (
                                upper(batch_no) = 'YHYY' 
                                OR (
                                    name RLIKE '69折|6.9折|8.8折' 
                                    AND small_type IN ('ALIPAY_BIZ_VOUCHER','ALIPAY_DISCOUNT_VOUCHER')
                                ) 
                                OR MEMO IN ('3','4')
                            )
                        and 
        ) t
WHERE   cnt > 3
ORDER by table_bill_id
;


SELECT * FROM edw_prd.dwt_mbr_discount_money_detail_mi t LIMIT 100;



SELECT * FROM uds_dev.ads_mbr_tripartite_coupon_df_tmp_1201 LIMIT 100;


SELECT * from uds.ads_mbr_discount_money_detail_mi_v2;


SELECT  *
FROM    udi.ods_trade_order_main_di
WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
LIMIT   1000
;