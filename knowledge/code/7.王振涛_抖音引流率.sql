-- SELECT  DISTINCT activity_parent_type
-- FROM    edw_prd.dwd_mbr_new_coupon_record_df
-- WHERE   ds = '${bizdate}'
-- ;
-- activity_parent_type
-- \N
-- 会员权益
-- 商城兑换
-- 嗨捞卡
-- 夜宵卡
-- 抖音
-- 私域
-- 精准投放
-- 门店
SELECT  months
        ,核销总人数
        ,拉新人数
        ,拉新人数 / 核销总人数 AS 拉新率
        ,促活人数
        ,促活人数 / 核销总人数 AS 促活率
        ,复购人数
        ,复购人数 / 核销总人数 AS 复购率
        ,召回人数
        ,召回人数 / 核销总人数 AS 召回率
FROM    (
            SELECT  months
                    ,COUNT(DISTINCT pos.mbr_id) AS 核销总人数
                    ,COUNT(DISTINCT CASE WHEN mbr_store.is_new_mbr = 'Y' THEN pos.mbr_id ELSE NULL END) 拉新人数
                    ,COUNT(DISTINCT CASE WHEN mbr_store.is_activating_mbr = 'Y' THEN pos.mbr_id ELSE NULL END) 促活人数
                    ,COUNT(DISTINCT CASE WHEN mbr_store.is_repeat_mbr = 'Y' THEN pos.mbr_id ELSE NULL END) 复购人数
                    ,COUNT(DISTINCT CASE WHEN mbr_store.is_recall_mbr = 'Y' THEN pos.mbr_id ELSE NULL END) 召回人数
            FROM    (
                        SELECT  SUBSTR(ds,1,6) AS months
                                ,mbr_id --会员ID
                                ,pos_id
                                ,store_code --消费门店编码
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   SUBSTR(ds,1,6) = '${months}'
                        AND     (
                                    mbr_id IS NOT NULL
                                    AND     mbr_id != ''
                        )
                        AND     pay_status = '2'
                        AND     (
                                    is_empl_dining = 0
                                    OR      discount_rate > 80
                        )
                        GROUP BY mbr_id
                                 ,store_code
                                 ,pos_id
                                 ,SUBSTR(ds,1,6)
                    ) pos
            INNER JOIN  (
                            SELECT  DISTINCT check_code
                            FROM    edw_prd.dwd_mbr_new_coupon_record_df
                            WHERE   ds = '${bizdate}'
                            AND     SUBSTR(verifi_time,1,7) = '2023-06'
                            AND     activity_parent_type = '抖音'
                        ) dy_coupon
            ON      pos.pos_id = dy_coupon.check_code
            INNER JOIN  (
                            SELECT  DISTINCT mbr_id -- ,store_code
                                    ,is_new_mbr -- ,is_repeat_mbr
                                    ,is_activating_mbr
                                    ,is_repeat_mbr
                                    ,is_recall_mbr
                            FROM    edw_prd.dws_mbr_store_bill_mi
                            WHERE   ms = '${months}'
                        ) mbr_store
            ON      pos.mbr_id = mbr_store.mbr_id
            GROUP BY months
        ) t
;