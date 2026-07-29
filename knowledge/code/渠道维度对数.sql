CREATE TABLE tmp_wl_01_1222 LIFECYCLE 1 AS WITH pos_tmp AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= 20230101 AND store_type = '大陆' AND pay_status = '2'
)
--将账单对应的会员是否有过历史消费等，打上标签
--支付宝 + 美团 +抖音
SELECT  range_type
        ,range_value
        ,channel
        ,hx_mbr_num
        ,hx_new_mbr
        ,ch_person_num_30days
        ,ch_person_num_30_90days
        ,ch_person_num_90_180days
        ,(
            hx_mbr_num-hx_new_mbr-ch_person_num_30days-ch_person_num_30_90days-ch_person_num_90_180days
        ) ch_person_num_180days
FROM    (
            SELECT  UUID() AS data_id    -- 数据ID
                    ,GETDATE() AS etl_time
                    ,range_type
                    ,range_value
                    ,coupon_all.channel AS channel    --渠道名称
                    -- 平台流量指标	
                    ,NULL AS imp_times    --曝光次数（万）
                    ,NULL AS CTR    --CTR
                    ,NULL AS access_times    --访问次数（万）
                    -- 转化效果指标:访购率,核销券比例,人均核销金额（元）
                    ,NULL AS visit_num    --访问用户数
                    ,NULL AS purchase_num    --购买用户数
                    ,COUNT(DISTINCT pos.mbr_id) AS pos_mbr_num    --订单用户数
                    ,COUNT(DISTINCT pos.pos_id) AS pos_num    --订单数
                    ,CAST(SUM(pos.actual_bill_money) AS DOUBLE) AS pos_actual_bill_money    --账单实付金额
                    ,CAST(SUM(pos.bill_origin_money) AS DOUBLE) AS pos_origin_bill_money    --账单原始金额
                    ,COUNT(DISTINCT pos.mbr_id) AS hx_mbr_num    --核销用户数
                    ,COUNT(DISTINCT pos.pos_id) AS hx_pos_num    --核销订单数
                    ,SUM(coupon_all.coupon_num) AS hx_coupon_num    --核销券数（万）
                    ,NULL AS gmv    --"GMV（万元）" 用户支付金额
                    ,CAST(SUM(coupon_all.hx_money) AS DOUBLE) AS gtv    --"GTV（万元）" 用户购买优惠券金额
                    -- 经营效果指标	:"引流桌数（万）","引流金额（万元）",引流翻台率,引流桌数贡献率,引流门店新增金额（万元）
                    ,CAST(
                        SUM(CASE WHEN pos.pos_id IS NOT NULL THEN pos.actual_bill_money END) AS DOUBLE
                    ) AS hx_actual_bill_money    --账单实付金额
                    ,CAST(
                        SUM(CASE WHEN pos.pos_id IS NOT NULL THEN pos.bill_origin_money END) AS DOUBLE
                    ) AS hx_origin_bill_money    --账单原始金额
                    ,SUM(
                        coupon_all.org_table_num * (
                            CASE    WHEN coupon_all.bill_discount_money = 0 AND coupon_all.flag = 'A' THEN NVL(coupon_all.discount_money / coupon_all.bill_discount_money,coupon_all.total_repeat_counts) 
                                    ELSE NVL(coupon_all.discount_money / coupon_all.bill_discount_money,0) 
                            END
                        )
                    ) AS busi_table_num_weight    -- 引流核销桌数(统计桌数)
                    ,SUM(
                        coupon_all.table_num_assess * (
                            CASE    WHEN coupon_all.bill_discount_money = 0 AND coupon_all.flag = 'A' THEN NVL(coupon_all.discount_money / coupon_all.bill_discount_money,coupon_all.total_repeat_counts) 
                                    ELSE NVL(coupon_all.discount_money / coupon_all.bill_discount_money,0) 
                            END
                        )
                    ) AS table_num_assess_weight    -- 引流营业桌数(营业桌数)
                    ,SUM(
                        coupon_all.busi_table_cou * (
                            CASE    WHEN coupon_all.bill_discount_money = 0 AND coupon_all.flag = 'A' THEN NVL(coupon_all.discount_money / coupon_all.bill_discount_money,coupon_all.total_repeat_counts) 
                                    ELSE NVL(coupon_all.discount_money / coupon_all.bill_discount_money,0) 
                            END
                        )
                    ) AS busi_table_cou_weight    -- 引流考核桌数(考核桌数)
                    ,NULL AS yl_fantai_rate    --引流翻台率
                    ,NULL AS yl_table_num_rate    --引流桌数贡献率
                    ,CAST(
                        SUM(NVL(pos.actual_bill_money,0)) - ( SUM(coupon_all.hx_money) ) AS DOUBLE
                    ) AS yl_new_money    --引流门店新增金额（万元）
                    ,NULL AS ROI    --ROI
                    ,NULL AS yl_cost_table_avg    --桌均引流成本（元/桌）
                    -- 新老客运营效果指标	
                    ,COUNT(
                        DISTINCT IF(mbr_bill_new.mbr_id IS NOT NULL,pos.mbr_id,NULL)
                    ) AS hx_new_mbr    -- "品牌核销新客（万人）"
                    ,COUNT(
                        DISTINCT IF(mbr_bill_ch.ch_type = '30天促活',pos.mbr_id,NULL)
                    ) AS ch_person_num_30days    --"30天促活人数（万人）"
                    ,SUM(
                        IF(mbr_bill_ch.ch_type = '30天促活',pos.actual_bill_money,NULL)
                    ) AS ch_money_30days    --30天促活金额（万元）
                    ,COUNT(
                        DISTINCT IF(mbr_bill_ch.ch_type = '30-90天促活',pos.mbr_id,NULL)
                    ) AS ch_person_num_30_90days    --"30-90天促活人数（万人）"
                    ,SUM(
                        IF(mbr_bill_ch.ch_type = '30-90天促活',pos.actual_bill_money,NULL)
                    ) AS ch_money_30_90days    --30-90天促活金额（万元）
                    ,COUNT(
                        DISTINCT IF(mbr_bill_ch.ch_type = '90-180天促活',pos.mbr_id,NULL)
                    ) AS ch_person_num_90_180days    --"90-180天促活人数（万人）"
                    ,SUM(
                        IF(mbr_bill_ch.ch_type = '90-180天促活',pos.actual_bill_money,NULL)
                    ) AS ch_money_90_180days    --90-180天促活金额（万元）
                    ,COUNT(
                        DISTINCT IF(mbr_bill_ch.ch_type = '180天以上',pos.mbr_id,NULL)
                    ) AS ch_person_num_180days    --"180天以上促活人数（万人）"
                    ,SUM(
                        IF(mbr_bill_ch.ch_type = '180天以上',pos.actual_bill_money,NULL)
                    ) AS ch_money_180days    --180天以上促活金额（万元）
            FROM    (
                        -- 日
                        SELECT  '天维度' AS range_type
                                ,ds AS range_value
                                ,*
                        FROM    pos_tmp
                        WHERE   ds = 20231201
                        AND     store_name = '太原一店'    --SUBSTRING(ds,1,6) = '${cur_month}'
                        UNION ALL    -- 月
                        SELECT  '月维度' AS range_type
                                ,SUBSTRING(ds,1,6) AS range_value
                                ,*
                        FROM    pos_tmp
                        WHERE   ds >= 20231201
                        AND     store_name = '太原一店'    --SUBSTRING(ds,1,6) = '${cur_month}'
                    ) pos INNER
            JOIN    (
                        SELECT  TO_CHAR(busi_date,'yyyymmdd') AS ds
                                ,pos_id
                                ,store_code
                                ,store_name
                                ,two_discount_type AS channel
                                ,activity_name
                                ,busi_table_cou    --统计桌数(锅底)
                                ,org_table_num    --折算前考核桌数
                                ,table_num_assess    --考核桌数
                                ,discount_money    --优惠金额
                                ,bill_discount_money    --账单优惠金额
                                ,pay_discount_money    --优惠明细汇总金额
                                ,finance_discount_money    --财务认准的优惠总金额
                                ,bill_origin_money    --账单原始金额
                                ,actual_bill_money    --账单实付金额
                                ,coupon_num    --核销券数
                                ,coupon_num * sell_price AS hx_money    --用户购买优惠券金额
                                ,'A' AS flag
                                ,1 / COUNT(1) OVER (PARTITION BY pos_id ) AS total_repeat_counts
                        FROM    edw_prd.dwt_mbr_discount_money_detail_by_coupon_mi
                        WHERE   ms >= 202308
                        AND     two_discount_type IN ('抖音','支付宝','美团')
                    ) coupon_all
            ON      pos.pos_id = coupon_all.pos_id
            LEFT JOIN (
                          -- 拉新:计算会员的第一次消费时间
                          SELECT  DISTINCT mbr_id
                                  ,TO_CHAR(DATEADD(first_bill_time,-8,'hh'),'yyyymmdd') AS ds
                          FROM    edw_prd.dws_mbr_bill_df
                          WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
                      ) mbr_bill_new
            ON      pos.ds = mbr_bill_new.ds
            AND     pos.mbr_id = mbr_bill_new.mbr_id
            LEFT JOIN (
                          -- 促活老客进行分层：30天促活、30-90天促活、90-180天促活、180天以上
                          SELECT  pos_id
                                  ,mbr_id
                                  ,CASE    WHEN DATEDIFF(bill_time,last_rn,'dd') < 30 THEN '30天促活'
                                           WHEN DATEDIFF(bill_time,last_rn,'dd') < 90 THEN '30-90天促活'
                                           WHEN DATEDIFF(bill_time,last_rn,'dd') < 180 THEN '90-180天促活'
                                           WHEN DATEDIFF(bill_time,last_rn,'dd') >= 180 THEN '180天以上' 
                                   END AS ch_type
                          FROM    (
                                      SELECT  pos_id
                                              ,mbr_id
                                              ,bill_time
                                              ,LAG(bill_time) OVER (PARTITION BY mbr_id ORDER BY bill_time ) AS last_rn
                                      FROM    pos_tmp
                                  ) t
                        --   GROUP BY pos_id
                        --            ,mbr_id
                        --            ,CASE    WHEN DATEDIFF(bill_time,last_rn,'dd') < 30 THEN '30天促活'
                        --                     WHEN DATEDIFF(bill_time,last_rn,'dd') < 90 THEN '30-90天促活'
                        --                     WHEN DATEDIFF(bill_time,last_rn,'dd') < 180 THEN '90-180天促活'
                        --                     WHEN DATEDIFF(bill_time,last_rn,'dd') >= 180 THEN '180天以上' 
                        --             END
                      ) mbr_bill_ch
            ON      pos.pos_id = mbr_bill_ch.pos_id
            AND     pos.mbr_id = mbr_bill_ch.mbr_id
            GROUP BY pos.range_type
                     ,pos.range_value
                     ,coupon_all.channel
        ) t
;

SELECT  *
FROM    tmp_wl_01_1222
;
WITH pos_tmp AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds >= 20230101
    AND     store_type = '大陆'
    AND     pay_status = '2'
    AND     mbr_id = '0100000054803093'
)
-- SELECT  pos_id
--         ,mbr_id
--         ,CASE   WHEN DATEDIFF(bill_time,last_rn,'dd') < 30 THEN '30天促活'
--                 WHEN DATEDIFF(bill_time,last_rn,'dd') < 90 THEN '30-90天促活'
--                 WHEN DATEDIFF(bill_time,last_rn,'dd') < 180 THEN '90-180天促活'
--                 WHEN DATEDIFF(bill_time,last_rn,'dd') >= 180 THEN '180天以上'
--         END AS ch_type
-- FROM    (
            SELECT  *
            FROM    (
                        SELECT  pos_id
                                ,mbr_id
                                ,bill_time
                                ,LAG(bill_time) OVER (PARTITION BY mbr_id ORDER BY bill_time ) AS last_rn
                        FROM    pos_tmp
                        WHERE   mbr_id IS NOT NULL
                    ) t
            WHERE   last_rn IS NOT NULL
--         ) t
-- GROUP BY pos_id
--          ,mbr_id
--          ,CASE   WHEN DATEDIFF(bill_time,last_rn,'dd') < 30 THEN '30天促活'
--                  WHEN DATEDIFF(bill_time,last_rn,'dd') < 90 THEN '30-90天促活'
--                  WHEN DATEDIFF(bill_time,last_rn,'dd') < 180 THEN '90-180天促活'
--                  WHEN DATEDIFF(bill_time,last_rn,'dd') >= 180 THEN '180天以上'
--          END
;
