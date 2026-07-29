-- 1.综合优惠拆解：拆解形式同”优惠活动对考核桌数影响拆解“看板，美团抖音下钻至具体活动名称（同渠道营销看板活动名称字段）				
-- 2.单优惠拆解：仅使用一种优惠的账单，各优惠导致考核桌数下降的占比				
-- 3.组合优惠因素拆解：叠加使用多种优惠的账单，各优惠组合导致考核桌数下降的占比				
-- 示例：				
-- 优惠名称 or 优惠组合	使用了该优惠帐单数	导致桌数下降占比		（券优惠金额/账单总优惠金额）*（考核前桌数-考核桌数）
DROP TABLE alg_prd_dev.activity_name_group_2_tmp_0913
;

CREATE TABLE alg_prd_dev.activity_name_group_2_tmp_0913
LIFECYCLE 1 AS
SELECT  IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解') AS 拆解类型
        ,CONCAT_WS('&',activity_name_group) AS 优惠组合
        ,bill_discount_type
        ,COUNT(DISTINCT pos_id) 使用了该优惠帐单数
        ,SUM(weight * table_num_sub) 导致桌数下降占比
FROM    (
            SELECT  t2.bill_discount_type
                    ,t1.pos_id
                    ,weight
                    ,(
                                table_num_assess_before - table_num_assess
                    ) AS table_num_sub
                    ,COLLECT_SET(CONCAT(t0.channel,'_',t0.dish_name)) AS activity_name_group
            FROM    alg_prd_dev.pos_activity_tmp_0914 t0
            INNER JOIN  (
                            SELECT  busi_date
                                    ,store_code
                                    ,store_name
                                    ,activity_parent_type
                                    ,activity_type
                                    ,activity_name
                                    ,pos_id
                                    ,busi_table_cou --统计桌数
                                    ,table_num_assess_before --考核桌数_折算前
                                    ,table_num_assess --考核桌数
                                    ,CASE   WHEN total_reduce_money = 0 THEN 1
                                            WHEN total_reduce_money != 0 THEN (
                                                        reduce_money / total_reduce_money
                                            )
                                    END AS weight
                            FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                            WHERE   ms BETWEEN 202301 AND 202309
                        ) t1
            ON      t0.pos_id = t1.pos_id
            INNER JOIN  (
                            -- 门店本次消费情况
                            SELECT  DISTINCT pos_id
                                    ,(
                                                CASE   WHEN t_scope.discount_code IN (69,88) THEN '大学生账单'
                                                        WHEN t_scope.discount_scope IN (100,88) THEN '非大学生不折算帐单'
                                                        WHEN t_scope.discount_scope IN (80) THEN '折算为0.9账单'
                                                        WHEN t_scope.discount_scope IN (70) THEN '折算为0.7账单'
                                                        ELSE '折算为0账单'
                                                END
                                    ) AS bill_discount_type -- 营业桌数(考核)
                                    -- ,(
                                    --             CASE   WHEN t_scope.discount_code IN (69,88)
                                    --                         OR t_scope.discount_scope IN (100,88) THEN t_scope.assess_table_cou
                                    --                     WHEN t_scope.discount_scope IN (80) THEN t_scope.assess_table_cou * 0.9
                                    --                     WHEN t_scope.discount_scope IN (70) THEN t_scope.assess_table_cou * 0.7
                                    --                     ELSE 0
                                    --             END
                                    -- ) AS table_num_assess -- 营业桌数(考核)
                            FROM    (
                                        SELECT  CASE    WHEN t_pos.is_empl_dining = '1'
                                                            AND t_pos.is_ustu_discount != '1'
                                                            AND t_pos.discount_rate <= 50 THEN 50
                                                        WHEN t_pos.is_empl_dining = '1'
                                                            AND t_pos.is_ustu_discount != '1'
                                                            AND t_pos.discount_rate <= 80
                                                            AND t_pos.discount_rate > 50 THEN 80
                                                        WHEN t_pos.is_ustu_discount = '1'
                                                            AND t_pos.discount_rate <= 69 THEN 69
                                                        WHEN t_pos.is_ustu_discount = '1'
                                                            AND t_pos.discount_rate <= 88
                                                            AND t_pos.discount_rate > 69 THEN 88
                                                        ELSE -1
                                                END AS discount_code -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)
                                                ,CASE   WHEN (
                                                                    t_pos.is_ustu_discount != '1'
                                                                        AND NVL(t_pos.rate,0) >= 1
                                                        )
                                                            OR (
                                                                    t_pos.is_ustu_discount = '1'
                                                                        AND t_pos.discount_rate IS NULL
                                                        ) THEN 100
                                                        WHEN t_pos.is_ustu_discount != '1'
                                                            AND NVL(t_pos.rate,0) >= 0.88
                                                            AND NVL(t_pos.rate,0) < 1 THEN 88
                                                        WHEN t_pos.is_ustu_discount != '1'
                                                            AND NVL(t_pos.rate,0) >= 0.8
                                                            AND NVL(t_pos.rate,0) < 0.88 THEN 80
                                                        WHEN t_pos.is_ustu_discount != '1'
                                                            AND NVL(t_pos.rate,0) >= 0.7
                                                            AND NVL(t_pos.rate,0) < 0.8 THEN 70
                                                        WHEN t_pos.is_ustu_discount != '1'
                                                            AND NVL(t_pos.rate,0) < 0.7 THEN 00
                                                        ELSE NULL
                                                END AS discount_scope -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)
                                                ,*
                                        FROM    (
                                                    SELECT  * -- 账单id
                                                            ,(
                                                                        CASE   WHEN bill_origin_money >= 50
                                                                                    AND bill_origin_money != NVL(goods_money,0) THEN CASE   WHEN bill_origin_money >= 300
                                                                                            AND NVL(busi_table_cou,0) = 0 THEN 1
                                                                                        ELSE NVL(busi_table_cou,0)
                                                                                END
                                                                                ELSE 0
                                                                        END
                                                            ) AS assess_table_cou -- 营业桌数(考核折合前)
                                                            ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate -- 账单实际折扣率(实收金额/原始金额)
                                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                                    WHERE   SUBSTR(ds,1,6) BETWEEN 202301 AND 202309
                                                    AND     store_type = '大陆'
                                                    AND     pay_status = '2'
                                                ) t_pos
                                    ) t_scope
                        ) t2
            ON      t1.pos_id = t2.pos_id
            WHERE   bill_discount_type IN ('折算为0.9账单','折算为0.7账单','折算为0账单')
            GROUP BY t2.bill_discount_type
                     ,t1.pos_id
                     ,weight
                     ,(
                                 table_num_assess_before - table_num_assess
                     )
        ) tt
GROUP BY bill_discount_type
         ,activity_name_group
         ,IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解')
;

SELECT  *
FROM    alg_prd_dev.activity_name_group_2_tmp_0913
LIMIT   100
;

SELECT  COUNT(1)
FROM    alg_prd_dev.activity_name_group_2_tmp_0913
;
