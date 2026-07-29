-- 【一】22.1-23.9各月翻台率及账单折扣分布								
-- 月	考核翻台率	总帐单数/餐位数	总账单数	大学生账单占比	非大学生不折算帐单占比	折算为0.9账单占比	折算为0.7账单占比	折算为0账单占比
SELECT  t1.ms
        ,t2.ms_pos_num 总账单数
        ,SUM(IF(bill_discount_type = '大学生账单',pos_num,0) / t2.ms_pos_num) 大学生账单占比
        ,SUM(IF(bill_discount_type = '非大学生不折算帐单',pos_num,0) / t2.ms_pos_num) 非大学生不折算帐单占比
        ,SUM(IF(bill_discount_type = '折算为0.9账单',pos_num,0) / t2.ms_pos_num) `折算为0.9账单占比`
        ,SUM(IF(bill_discount_type = '折算为0.7账单',pos_num,0) / t2.ms_pos_num) `折算为0.7账单占比`
        ,SUM(IF(bill_discount_type = '折算为0账单',pos_num,0) / t2.ms_pos_num) `折算为0账单占比`
FROM    (
            SELECT  SUBSTR(ds,1,6) AS ms
                    ,bill_discount_type
                    ,COUNT(DISTINCT pos_id) pos_num
            FROM    (
                        -- 门店本次消费情况
                        SELECT  *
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
                    ) main
            GROUP BY SUBSTR(ds,1,6)
                     ,bill_discount_type
        ) t1
INNER JOIN  (
                SELECT  SUBSTR(ds,1,6) ms
                        ,COUNT(DISTINCT pos_id) ms_pos_num
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   SUBSTR(ds,1,6) BETWEEN 202301 AND 202309
                AND     store_type = '大陆'
                AND     pay_status = '2'
                GROUP BY SUBSTR(ds,1,6)
            ) t2
ON      t1.ms = t2.ms
GROUP BY t1.ms
         ,t2.ms_pos_num
ORDER BY t1.ms
;


