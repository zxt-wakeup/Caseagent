--odps sql 
--********************************************************************--
--创建时间:2023-07-28 13:35:38
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

--odps sql 
--********************************************************************--
--author:刘曼谛
--create time:2023-04-13 15:35:39
--********************************************************************--
--select count(*)  from 20230703_temp;
DROP TABLE IF EXISTS 20230703_temp
;

CREATE TABLE 20230703_temp
LIFECYCLE 7 AS
SELECT  template_id 券ID --  t.coupon_name sku名称
        ,pos.pos_id 账单编号
        ,busi_table_cou
        ,verifi_day 核销日期
        ,bill_money 账单金额
        ,bill_origin_money 账单原始金额
        ,account_money 账单应付款
        ,allowance_money 折让金额
        ,coupon_money 现金券金额
        ,coupon_use_money 使用消费券金额
        ,discount_money 折扣金额
        ,dish_money 菜品金额
        ,free_charge_money 免单金额
        ,gift_card_money 赠卡金额
        ,gift_dish_money 赠菜金额
        ,ignore_money 抹零金额
        ,points_money 积分抵现金额
        ,reduce_money 优惠金额
        ,retreat_dish_money 退菜金额
        ,service_money 服务费
        ,goods_money 商品收入
        ,receivable_money 应收金额
        ,actual_bill_money 实付金额
FROM    (
            SELECT  mbr_id
                    ,ds
                    ,pos_id
                    ,busi_table_cou
                    ,bill_money
                    ,bill_origin_money
                    ,account_money
                    ,allowance_money
                    ,coupon_money
                    ,coupon_use_money
                    ,discount_money
                    ,dish_money
                    ,free_charge_money
                    ,gift_card_money
                    ,gift_dish_money
                    ,ignore_money
                    ,points_money
                    ,reduce_money
                    ,retreat_dish_money
                    ,service_money
                    ,goods_money
                    ,receivable_money
                    ,actual_bill_money --最近的消费时间
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '${start}'
            AND     ds <= '${end}'
            AND     mbr_id IS NOT NULL
            AND     TRIM(mbr_id) != ''
            AND     LENGTH(TRIM(mbr_id)) <= 31
            AND     bill_origin_money > 0
            AND     store_type = '大陆' -- AND     store_name LIKE '贵阳%'
            AND     pay_status = '2'
            AND     sales_mode IN (1) -- where rn = 1
        ) pos
LEFT JOIN   (
                SELECT  template_id
                        ,coupon_name
                        ,check_code pos_id
                        ,TO_CHAR(verifi_time,'yyyymmdd') verifi_day
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     TO_CHAR(verifi_time,'yyyymmdd') BETWEEN '20230801' AND '20230831'
                AND     is_hx = 'Y'
                AND     template_id IN ('h459437582400946176','h459427886983819264','h472464238722277376','h485456701115301888','h459438644184809472','h459427887025762304','h472464238764220416','h485456701165633536','h465187686568304640','h475359992842428416','h487316300122836992','h465187686610247680','h475359992888565760','h487316300177362944')
            ) coupon
ON      pos.pos_id = coupon.pos_id
;

SELECT  COUNT(*)
FROM    20230703_temp
;

SELECT  SUM(实付金额)
FROM    20230703_temp
;

