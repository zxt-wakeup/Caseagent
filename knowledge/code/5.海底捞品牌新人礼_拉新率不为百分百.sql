-- 870964390\881446827，两个项目都是海底捞品牌新人礼，仅针对海底捞会员新客，但目前渠道数据看板的拉新率不是100%，辛苦定位一下问题，谢谢。@陈恒
-- SELECT  *
-- FROM    uds.ads_mbr_tripartite_coupon_di
-- ;
-- 美团券
DROP TABLE IF EXISTS hx_tmp0815
;

CREATE TABLE hx_tmp0815
LIFECYCLE 1 AS
SELECT  DISTINCT pos.ds
        ,pos_id
        ,pos.mbr_id
        ,store_code
        ,mbr_bill.first_bill_time
        ,mbr_bill.last_bill_time
FROM    (
            SELECT  ds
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
                     ,ds
        ) pos
INNER JOIN  (
                SELECT  table_bill_id
                        ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee --券名称
                        ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId --券模版id
                        ,"美团" AS pay_way_name
                FROM    udi.ods_pos_pro_pay_detail_df
                WHERE   SUBSTR(ds,1,6) = '${months}' --ds >= 20230101
                AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IN ('870964390','881446827')
                AND     dr = 'N'
            ) mt_coupon
ON      pos.pos_id = mt_coupon.table_bill_id
LEFT JOIN   (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,first_bill_time
                        ,last_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   SUBSTR(ds,1,6) = '${months}'
                AND     TO_CHAR(first_bill_time,'yyyymmdd') = ds
            ) mbr_bill
ON      pos.ds = mbr_bill.ds
AND     pos.mbr_id = mbr_bill.mbr_id
;

SELECT  *
FROM    hx_tmp0815
;


-- 查看是否为新用户
SELECT  *
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = '${bizdate}'
AND     mbr_id = '1-9176872524'
;

-- 查看核销券的订单
SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = 20230801
AND     pos_id = '5D9D383064B72120020040FF378C4000'
;