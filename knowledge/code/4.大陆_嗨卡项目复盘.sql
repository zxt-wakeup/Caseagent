-- 嗨卡交易id
SELECT  SUBSTR(hi_card_id,-13,13) AS bill_no
FROM    alg_prd_dev.hi_card_tmp_0830
;

SELECT  MAX(SUBSTR(hi_card_id,-13,6))
        ,MIN(SUBSTR(hi_card_id,-13,6))
FROM    alg_prd_dev.hi_card_tmp_0830
;
-- 14362

SELECT  COUNT(1)
FROM    alg_prd_dev.hi_card_tmp_0830
;
-- 13473

SELECT  COUNT(DISTINCT hi_card_id)
FROM    alg_prd_dev.hi_card_tmp_0830
;

SELECT  DISTINCT bill_no
        ,store_code
FROM    (
            SELECT  hi_card_id
                    ,SUBSTR(hi_card_id,-13,13) AS bill_no
            FROM    alg_prd_dev.hi_card_tmp_0830
        ) t1 INNER
JOIN    (
            SELECT  DISTINCT trade_no
                    ,store_code
            FROM    uds.ads_mbr_hic_consu_detail_df
            WHERE   ds = 20230829
        ) t2
ON      t1.hi_card_id = t2.trade_no
;
-- 关联pos_id

SELECT  DISTINCT trade_no
        ,cmb_order_no
FROM    uds.ads_mbr_hic_consu_detail_df
WHERE   ds = 20230829
;
-- 订单表

SELECT  mbr_id
        ,*
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN '20220901'
AND     '20230803'
AND     pay_status = '2'
AND     store_type = '大陆'    -- AND (mbr_id IS NOT NULL OR mbr_id != '')
AND     sales_mode = 1    -- '堂吃'
AND     is_empl_dining = 0    -- 非员工餐
AND     busi_table_cou > 0    -- 桌数大于0，也就是下了锅底的订单
;
-- result

DROP TABLE alg_prd_dev.hi_card_tmp_result_0831 ;

CREATE TABLE alg_prd_dev.hi_card_tmp_result_0831
LIFECYCLE 1 AS
WITH tmp1 AS 
(
    SELECT  DISTINCT bill_no
            ,store_code
            ,hi_card_id
    FROM    (
                SELECT  DISTINCT hi_card_id
                        ,SUBSTR(hi_card_id,-13,13) AS bill_no
                FROM    alg_prd_dev.hi_card_tmp_0830
            ) t1
    LEFT JOIN   (
                    SELECT  DISTINCT trade_no
                            ,store_code
                    FROM    uds.ads_mbr_hic_consu_detail_df
                    WHERE   ds = 20230829
                ) t2
    ON      t1.hi_card_id = t2.trade_no
)
,pos AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN '20220901' AND '20230803'
    AND     pay_status = '2'
)
,new_coupon_record AS 
(
    SELECT  check_code
            ,SUM(IF(activity_parent_type = '会员权益',b.verify_reduce_money,0)) AS 会员权益
            ,SUM(IF(activity_parent_type = '商城兑换',b.verify_reduce_money,0)) AS 商城兑换
            ,SUM(IF(activity_parent_type = '嗨捞卡',b.verify_reduce_money,0)) AS 嗨捞卡
            ,SUM(IF(activity_parent_type = '夜宵卡',b.verify_reduce_money,0)) AS 夜宵卡
            ,SUM(IF(activity_parent_type = '抖音',b.verify_reduce_money,0)) AS 抖音
            ,SUM(IF(activity_parent_type = '私域',b.verify_reduce_money,0)) AS 私域
            ,SUM(IF(activity_parent_type = '精准投放',b.verify_reduce_money,0)) AS 精准投放
            ,SUM(IF(activity_parent_type = '门店',b.verify_reduce_money,0)) AS 门店
            ,SUM(
                IF(activity_parent_type IS NULL OR activity_parent_type = '' OR activity_parent_type NOT IN ('会员权益','商城兑换','嗨捞卡','夜宵卡','抖音','私域','精准投放','门店'),b.verify_reduce_money,0)
            ) AS 其他
    FROM    (
                SELECT  mbr_id
                        ,check_code
                        ,verify_reduce_money
                        ,activity_parent_type
                        ,activity_type
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = '20230830'
                AND     is_hx = 'Y'
            ) b
    GROUP BY check_code --核销码    --券优惠金额    --渠道    -- 活动类型
) -- 按文件中订单编号提供优惠金额，
-- 交易金额：实际金额，订单金额：原订单金额，纵向列出各个优惠大类金额（'会员权益','商城兑换','嗨捞卡','夜宵卡','抖音','私域','精准投放','门店'；'嗨卡'），如无法列出用其他统计
SELECT  CONCAT('A',hi_card_id) 嗨卡交易账单编号
        ,pos_id 订单编号
        ,actual_bill_money 交易金额
        ,receivable_money 订单金额
        ,会员权益
        ,商城兑换
        ,嗨捞卡
        ,夜宵卡
        ,抖音
        ,私域
        ,精准投放
        ,门店
        ,其他
FROM    tmp1
LEFT JOIN pos
ON      pos.store_code = tmp1.store_code
AND     pos.bill_no = tmp1.bill_no
LEFT JOIN new_coupon_record
ON      pos.pos_id = new_coupon_record.check_code
;

SELECT  COUNT(*)
FROM    alg_prd_dev.hi_card_tmp_result_0831
;






