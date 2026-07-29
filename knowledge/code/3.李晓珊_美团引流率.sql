-- 6月份美团券
-- SELECT  DISTINCT template_id
-- FROM    uds.ads_mbr_tripartite_coupon_di
-- WHERE   SUBSTR(ds,1,6) = '202306'
-- ;

-- SELECT  table_bill_id
--         ,SIZE(SPLIT(GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList"),'},{')) AS sum_quan --核销券数量
--         ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee --券名称
--         ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId --券模版id
--         ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealPrice") AS dealPrice --售价
--         ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealValue") AS dealValue --原价
--         ,"美团" AS pay_way_name
-- FROM    udi.ods_pos_pro_pay_detail_df
-- WHERE   SUBSTR(ds,1,6) = '202306'
-- AND     dr = 'N'
-- ;

-- -- 6月份订单数据
-- SELECT  mbr_id AS mbr_id --会员ID
--         ,store_code AS store_code --消费门店编码
--         ,COUNT(*) AS bill_cou --当月消费次数
--         ,SUM(actual_bill_money) AS bill_money --当月消费金额
--         ,SUM(busi_table_cou) AS bill_table_num --当月消费桌数
--         ,SUM(person_cou) AS bill_pernon_cou --当月就餐人数
--         ,MAX(bill_time) AS last_bill_time --当月最后一次就餐时间
-- FROM    edw_prd.dwd_trd_pos_bill_di
-- WHERE   SUBSTR(ds,1,6) = '202306'
-- AND     (
--             mbr_id IS NOT NULL
--             AND     mbr_id != ''
-- )
-- AND     pay_status = '2'
-- AND     (
--             is_empl_dining = 0
--             OR      discount_rate > 80
-- )
-- GROUP BY mbr_id
--          ,store_code
-- ;

-- -- 拉新+促活
-- SELECT  DISTINCT mbr_id
--         ,store_code
--         ,is_new_mbr
--         ,is_repeat_mbr
--         ,is_activating_mbr
-- FROM    edw_prd.dws_mbr_store_bill_mi
-- WHERE   ms = 202306
-- ;

-- result
-- month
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
                            SELECT  table_bill_id
                                    ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee --券名称
                                    ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId --券模版id
                                    ,"美团" AS pay_way_name
                            FROM    udi.ods_pos_pro_pay_detail_df
                            WHERE   SUBSTR(ds,1,6) = '${months}'
                            AND     dr = 'N'
                        ) mt_coupon
            ON      pos.pos_id = mt_coupon.table_bill_id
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