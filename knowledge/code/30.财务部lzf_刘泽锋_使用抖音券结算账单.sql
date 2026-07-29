-- 账单编号	券id	券ID描述	渠道	核销日期	账单金额	账单原始金额	账单应付款	折让金额	现金券金额	使用消费券金额	
-- 折扣金额	菜品金额	免单金额	赠卡金额	赠菜金额	抹零金额	积分抵现金额	优惠金额	退菜金额	服务费	商品收入	应收金额	实付金额	
-- 会员ID	是否会员	账单使用此券数量	核销当日前3个月内是否有堂食消费	核销当日前6个月内是否有堂食消费	核销当日前12个月内是否有堂食消费
DROP TABLE IF EXISTS alg_prd_dev.douyin_coupon_detail_tmp_7month_0823
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.douyin_coupon_detail_tmp_7month_0823
LIFECYCLE 10 AS
SELECT  pos_id 账单编号
        ,template_id 券id
        ,remark 券ID描述
        ,channel 渠道
        ,verifi_time 核销日期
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
        ,pos.mbr_id 会员ID
        ,IF(pos.mbr_id IS NULL OR pos.mbr_id = '','否','是') 是否会员
        ,coupon_num 账单使用此券数量
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 90 THEN '是'
                ELSE '否'
        END 核销当日前3个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 180 THEN '是'
                ELSE '否'
        END 核销当日前6个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,mbr_bill_1.last_bill_time) <= 365 THEN '是'
                ELSE '否'
        END 核销当日前12个月内是否有堂食消费
        ,CASE   WHEN DATEDIFF(bill_time,first_bill_time) = 0 THEN '是'
                ELSE '否'
        END 是否为首次消费
        ,pos.ds
FROM    edw_prd.dwd_trd_pos_bill_di pos
INNER JOIN  (
                SELECT  ds
                        ,check_code
                        ,template_id
                        ,benefit_name
                        ,remark
                        ,channel
                        ,verifi_time
                        ,COUNT(DISTINCT coupon_code) coupon_num
                FROM    edw_prd.dwd_mbr_coupon_record_df --uds.ads_mbr_coupon_record_di
                WHERE   ds = '${bizdate}'
                AND     is_hx = 'Y'
                AND     template_id IN ('h462765546873925632','h462765546722930688','h462765546811011072','h459405099053629440','h459406757160615936','h459405099129126912','h459406757219336192','h459407794936283136','h459411067768012800','h459407794990809088','h459411067814150144','h461247374297411584','h461247374364520448','h461950208267665408','h461950208355745792','h456909717606391809','h456909717585420288','h466263614514266112','h466263614585569280','h472435013631356928','h472435013702660096','h456911600385449984','h456911600414810113','h462766679017885696','h462766679072411648','h462766679118548992','h459427886983819264','h459427887025762304','h461950208406077440','h464016708188241920','h464012596943945728','h465251146784567296','h465598652845219840','h465201706199674880','h465201706241617920','h465201706287755264','h465201706329698304','h465201706417778688','h465201706371641344','h469451209980272640','h472464238676140032','h469825449636855808','yxk2307132012467423161592700928','h471744106805444608','h471744106885136384','h472068109482967040','h472068109537492992','h472068109587824640','h472068109642350592','h472068109692682240','h472068109747208192','h472068109797539840','h472454559171522560','h465182284875505664','h465187686459252736','h465182284934225920','h465187686526361600','h465187686652190720','h465187686568304640','h465187686610247680','h465192175061114880','h465192175115640832','h465192175170166784','h465192175220498432','h465192175275024384','h465194251025641472','h465194251075973120','h465201706149343232','h454347075825709056','h454346679394664449','h454346679377887233','h454346679356915712','h454346679268835328','h454346679314972673','h454346679294001153','h454346679335944192','h454344326631403520','h454344326706900992','h454344326681735168','h454344326656569344','h454349712377364481','h454349712406724609','h454350644507729920','h454350644532895745','h454349712348004352','h454344326551711744','h454344326606237697','h454344326581071873','h454344901933461504','h461950208523517952','h461950208569655296','h461950208473186304','h464378334412414976','h464378334458552320','h465251146511937536','h465251146562269184','h465251146608406528','h465251146654543872','h465251146696486912','h465251146742624256','h467749154771632128','h469807613224693760','h470183267901292544')
                GROUP BY ds
                         ,check_code
                         ,template_id
                         ,benefit_name
                         ,remark
                         ,channel
                         ,verifi_time
            ) coupon
ON      pos.pos_id = coupon.check_code
LEFT JOIN   (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,last_bill_time
                        ,first_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   SUBSTR(ds,1,6) = '${month}' --ds >= '${start}'
                --AND     ds <= '${end}'
            ) mbr_bill
ON      pos.ds = mbr_bill.ds
AND     pos.mbr_id = mbr_bill.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,last_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   SUBSTR(ds,1,6) = '${month}'
                OR      ds = TO_CHAR(DATE_ADD(TO_DATE(CONCAT('${month}','01'),'yyyymmdd'),-1),'yyyymmdd')
            ) mbr_bill_1
ON      pos.ds = TO_CHAR(DATE_ADD(TO_DATE(mbr_bill_1.ds,'yyyymmdd'),1),'yyyymmdd')
AND     pos.mbr_id = mbr_bill_1.mbr_id
WHERE   SUBSTR(pos.ds,1,6) = '${month}' --pos.ds >= '${start}'
--AND     pos.ds <= '${end}'
;

SELECT  COUNT(*)
FROM    alg_prd_dev.douyin_coupon_detail_tmp_7month_0823
;
