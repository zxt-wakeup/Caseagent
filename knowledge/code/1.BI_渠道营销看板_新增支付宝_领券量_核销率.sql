CREATE TABLE alg_prd_dev.ads_mbr_tripartite_coupon_di_0829 LIFECYCLE 1 AS WITH bill AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE SUBSTRING(ds, 1, 6) = '${cur_month}' AND pay_status = '2')
    --套餐名称    --订单日期    --门店名称    --账单ID    --券模版id      --原价    --售价    --支付渠道    --会员id    --核销桌数    --实际收入    --核销券    --券名称    --桌台账单ID    --门店ID    --券编号    --券名称    --门店名称    --券码id    --原价    --售价    --账单ID    --支付渠道    --核销桌数    --实际收入    --核销券    --券名称    --以防万一，进店消费时，没有登陆会员    --确认会员就消费过一次且消费时间为当天    -- 如果历史消费过，标志0,新会员，标志1    --如果90天内消费过，标志0,未消费，标志1    --日期应该前一天
    ,bill_dy AS (SELECT DISTINCT bill.ds    --抖音
    ,template_name dish_name    --套餐名称
    ,bill.busi_date    --订单日期
    ,bill.store_name
    ,bill.pos_id
    ,template_id AS template_id    --券模板id
    ,origin_price    --原价
    ,price    --售价
    ,b.channel channel    --支付渠道
    ,bill.mbr_id
    ,bill.busi_table_cou    --核销桌数
    ,bill.actual_bill_money    --实际收入
    ,b.sum_quan    --核销券
    ,b.coupon_name coupon_name FROM bill INNER JOIN (SELECT check_code , template_name , template_id , discount_price AS origin_price , TO_CHAR(discount_price - verify_reduce_money) AS price , '抖音' AS channel , coupon_name , COUNT(coupon_code) AS sum_quan FROM edw_prd.dwd_mbr_new_coupon_record_df WHERE ds = '${bizdate}' AND REPLACE(SUBSTR(verifi_time, 1, 7), '-', '') = '${cur_month}' AND activity_parent_type = '抖音' GROUP BY check_code , template_name , template_id , discount_price , verify_reduce_money , coupon_name) b ON bill.pos_id = b.check_code)    --券名称    --posID    --券模板名    --券模板ID    --原价    --售价    --券类型名称    ---核销量
    ,bill_zfb AS (SELECT DISTINCT bill.ds    -- 支付宝
    ,NULL dish_name    --套餐名称
    ,bill.busi_date    --订单日期
    ,bill.store_name
    ,bill.pos_id
    ,NULL AS template_id    --券模板id
    ,TO_CHAR(MONEY) AS origin_price    --原价
    ,TO_CHAR(MONEY) AS price    --售价
    ,b.channel    --支付渠道
    ,bill.mbr_id
    ,bill.busi_table_cou    --核销桌数
    ,bill.actual_bill_money    --实际收入
    ,b.sum_quan    --核销券
    ,b.name coupon_name FROM bill INNER JOIN (SELECT ds , table_bill_id , shop_id , coupon_code , name , SUM(MONEY) money , COUNT(name) sum_quan , "支付宝" AS channel FROM udi.ods_pos_pro_coupon_log_df WHERE ds = '${bizdate}' AND dr = 'N' AND name IN ('6.9折折扣券', '9.90元特价券', '8.8折折扣券') AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) GROUP BY ds , table_bill_id , shop_id , coupon_code , name) b ON bill.pos_id = b.table_bill_id)    --券名称
    ,bill_mt AS (SELECT DISTINCT bill.ds    --美团
    ,c.dish_name    --套餐名称
    ,bill.busi_date    --订单日期
    ,bill.store_name    --门店名称
    ,bill.pos_id    --账单ID
    ,b.dealId template_id    --券模版id
    ,b.dealValue AS origin_price    --原价
    ,b.dealPrice AS price    --售价
    ,b.channel    --支付渠道
    ,bill.mbr_id    --会员id
    ,bill.busi_table_cou    --核销桌数
    ,bill.actual_bill_money    --实际收入
    ,b.sum_quan    --核销券
    ,CASE WHEN b.typee = '10' THEN '套餐券' WHEN b.typee = '20' THEN '代金券' WHEN b.typee = '30' THEN '券包券' END AS coupon_name FROM bill INNER JOIN (SELECT table_bill_id , SIZE( SPLIT( GET_JSON_OBJECT(resp_msg, "$.content.dealCouponAmountDetailList") , '},{') ) AS sum_quan , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponAmountDetailList.[0].type") AS typee , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealId") AS dealId , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealPrice") AS dealPrice , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealValue") AS dealValue , "美团" AS channel FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' )) b ON bill.pos_id = b.table_bill_id INNER JOIN (SELECT DISTINCT dealId , dish_name FROM udi.ods_feishu_meituan_coupon_info_df WHERE ds = '${bizdate}') c ON b.dealId = c.dealId)    --券名称    --核销券数量    --券名称    --券模版id    --售价    --原价
    ,mbr_bill_t AS (SELECT DISTINCT bill_all.ds
    ,bill_all.dish_name
    ,bill_all.busi_date
    ,bill_all.store_name
    ,bill_all.template_id
    ,bill_all.origin_price
    ,bill_all.price
    ,bill_all.pos_id
    ,bill_all.channel
    ,bill_all.mbr_id
    ,bill_all.busi_table_cou
    ,bill_all.actual_bill_money
    ,bill_all.sum_quan
    ,bill_all.coupon_name
    ,store_bill_mi.is_new_mbr
    ,store_bill_mi.is_activating_mbr FROM (SELECT * FROM bill_dy UNION ALL SELECT * FROM bill_zfb UNION ALL SELECT * FROM bill_mt) bill_all LEFT JOIN (SELECT DISTINCT mbr_id, is_new_mbr, is_activating_mbr FROM edw_prd.dws_mbr_store_bill_mi WHERE ms = '${cur_month}') store_bill_mi ON bill_all.mbr_id = store_bill_mi.mbr_id    --上次消费时间在90-180天之剑为促活
)
-- INSERT
-- OVERWRITE
-- TABLE
-- ads_mbr_tripartite_coupon_di
-- PARTITION
-- (
-- ds
-- )
--支付宝 + 美团 +抖音
SELECT  UUID() AS data_id    -- 数据ID
        ,ds AS adb_time
        ,GETDATE() AS etl_time
        ,SUBSTR(REPLACE(t2.busi_date, '-', ''), 1, 8) AS busi_date    --核销日期
        ,t2.store_name    --门店名称
        ,t2.channel AS channel    --渠道名称
        ,coupon_name second_tag    --二级标签
        ,t2.dish_name    --套餐名称
        ,template_id AS template_id    --券模版ID
        ,CAST(t2.price AS DOUBLE) price    --售价
        ,CAST(t2.origin_price AS DOUBLE) AS origin_price    --原价
        ,t2.quantity AS coupon_num    --核销量
        ,t2.pos_num AS table_num    --核销桌数
        ,t2.mbr_num    --核销用户数
        ,t2.new_mbr_num    --品牌核销新客
        ,t2.mbr90_num    --90天促活
        ,t2.actual_bill_money    --订单实收
        ,CAST(
            IF(
                (t2.actual_bill_money - (t2.price * t2.quantity)) < 0
                ,0
                ,(t2.actual_bill_money - (t2.price * t2.quantity))
            ) AS DOUBLE
        ) AS other_money    --额外引流门店金额
        ,SUBSTR(REPLACE(t2.busi_date, '-', ''), 1, 8) AS ds
FROM    (
            SELECT  ds
                    ,busi_date
                    ,channel
                    ,template_id
                    ,dish_name
                    ,store_name
                    ,origin_price AS origin_price    --原价
                    ,price AS price    --售价
                    ,SUM(sum_quan) AS quantity    --核销量
                    ,SUM(busi_table_cou) pos_num    --核销桌数
                    ,COUNT(DISTINCT IF(mbr_id IS NOT NULL, mbr_id, NULL)) mbr_num
                    ,COUNT(DISTINCT IF(is_new_mbr = 1, mbr_id, NULL)) new_mbr_num    --会员ID历史没有在海底捞消费过的人数
                    ,COUNT(DISTINCT IF(is_activating_mbr = '1', mbr_id, NULL)) mbr90_num    --在当前日期来海底捞消费的会员中，往前推90天有在海底捞消费过的人数,90天内没消费过
                    ,SUM(actual_bill_money) actual_bill_money    --实际收入
                    ,coupon_name
            FROM    mbr_bill_t
            GROUP BY ds
                     ,busi_date
                     ,channel
                     ,template_id
                     ,dish_name
                     ,store_name
                     ,origin_price
                     ,price
                     ,coupon_name
        ) t2
;

SELECT  channel
        ,ds
FROM    alg_prd_dev.ads_mbr_tripartite_coupon_di_0829
GROUP BY channel
         ,ds
ORDER BY channel,ds
;



SELECT  channel
        ,ds
FROM    uds_dev.ads_mbr_tripartite_coupon_di
where ds >= 20230801
GROUP BY channel
         ,ds
ORDER BY channel,ds
;
