-- 引流口径：拉新会员和6个月未消费会员本次消费
SELECT  main.dish_code AS 套餐编码
        ,MAX(main.dish_full_name) AS 套餐名称
        ,SUM(main.quantity) AS 套餐销量
        ,SUM(main.busi_table_cou / main.total_repeat_count) AS 桌数
        ,COUNT(DISTINCT main.pos_id) AS 桌数2
FROM    (
            SELECT  dish.pos_id -- 账单id
                    ,dish.dish_code -- 菜品编码
                    ,dish.dish_full_name -- 菜品名称
                    ,NVL(dish.quantity,0) AS quantity --  菜品销量
                    ,pos.mbr_id -- 会员id
                    ,COALESCE(dish.actual_price,dish.dish_price) AS dish_price
                    ,pos.busi_table_cou -- 账单桌数
                    ,pos.actual_bill_money -- 账单收入
                    ,pos.bill_origin_money -- 账单原始收入
                    ,pos.person_cou -- 就餐人数
                    ,pos.bill_time --结账时间
                    ,pos.open_time --开台时间
                    ,COUNT(dish.pos_id) OVER (PARTITION BY dish.pos_id ) AS total_repeat_count -- 账单关联菜品时发散次数
            FROM    (
                        SELECT  *
                        FROM    edw_prd.dwd_trd_order_di
                        WHERE   ds BETWEEN '20230625' AND '20230831'
                        AND     dish_type = '4'
                        AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
                        AND     dish_code IN ('1000000190','1000000191')
                    ) dish
            INNER JOIN  (
                            SELECT  pos_id -- 账单id
                                    ,mbr_id -- 会员id
                                    ,busi_table_cou -- 账单桌数
                                    ,actual_bill_money -- 账单收入
                                    ,bill_origin_money -- 原始收入
                                    ,person_cou -- 就餐人数
                                    ,bill_time
                                    ,open_time
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds BETWEEN '20230625' AND '20230831'
                            AND     pay_status = '2'
                        ) pos
            ON      pos.pos_id = dish.pos_id
        ) main
GROUP BY main.dish_code
;

-- 2:探索桌数计算逻辑
SELECT  dish_code AS 套餐编码
        ,SUM(quantity) AS 套餐销量
FROM    (
            SELECT  dish.pos_id -- 账单id
                    ,dish.dish_code -- 菜品编码
                    ,dish.quantity
            FROM    (
                        SELECT  *
                        FROM    edw_prd.dwd_trd_order_di
                        WHERE   ds BETWEEN '20230625' AND '20230831'
                        AND     dish_type = '4'
                        AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
                        AND     dish_code IN ('1000000190','1000000191')
                    ) dish
            INNER JOIN  (
                            SELECT  DISTINCT pos_id -- 账单id
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds BETWEEN '20230625' AND '20230831'
                            AND     pay_status = '2'
                        ) pos
            ON      pos.pos_id = dish.pos_id
        ) main
GROUP BY main.dish_code
;

-- 计算套餐销售量
SELECT  dish.dish_code
        ,pos.mbr_id -- 会员id
        ,pos.busi_table_cou -- 账单桌数
        ,pos.actual_bill_money -- 账单收入
        ,pos.bill_origin_money -- 账单原始收入
        ,pos.person_cou -- 就餐人数
        ,pos.bill_time --结账时间
        ,pos.open_time --开台时间
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_trd_order_di
            WHERE   ds BETWEEN '20230625' AND '20230831'
            AND     dish_type = '4'
            AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
            AND     dish_code IN ('1000000190','1000000191')
        ) dish
INNER JOIN  (
                SELECT  pos_id -- 账单id
                        ,mbr_id -- 会员id
                        ,busi_table_cou -- 账单桌数
                        ,actual_bill_money -- 账单收入
                        ,bill_origin_money -- 原始收入
                        ,person_cou -- 就餐人数
                        ,bill_time
                        ,open_time
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds BETWEEN '20230625' AND '20230831'
                AND     pay_status = '2'
            ) pos
ON      pos.pos_id = dish.pos_id
GROUP BY dish_code
;

-- 一张券对应多个订单
SELECT  pos_id
        ,COUNT(1) cnt
FROM    edw_prd.dwd_trd_order_di
WHERE   ds BETWEEN '20230625' AND '20230831'
AND     dish_type = '4'
AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
AND     dish_code IN ('1000000190','1000000191')
GROUP BY pos_id
HAVING  cnt > 1
;

SELECT  *
FROM    edw_prd.dwd_trd_order_di
WHERE   ds BETWEEN '20230625' AND '20230831'
AND     dish_type = '4'
AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
AND     pos_id = '5E2ADC54916CF7DB03448EDF54A68000'
;

SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN '20230829' AND '20230901'
AND     pay_status = '2'
AND     pos_id = '5E2ADC54916CF7DB03448EDF54A68000'
;

-- 新_引流口径：拉新会员和6个月未消费会员本次消费
SELECT  main.dish_code AS 套餐编码
        ,MAX(main.dish_full_name) AS 套餐名称
        ,COUNT(DISTINCT main.pos_id) AS 引流桌数
        ,SUM(main.busi_table_cou / main.total_repeat_count) AS 引流桌数2
        ,SUM(main.actual_bill_money / main.total_repeat_count) AS 引流金额
FROM    (
            SELECT  dish.pos_id -- 账单id
                    ,dish.dish_code -- 菜品编码
                    ,dish.dish_full_name -- 菜品名称
                    ,NVL(dish.quantity,0) AS quantity --  菜品销量
                    ,pos.mbr_id -- 会员id
                    ,COALESCE(dish.actual_price,dish.dish_price) AS dish_price
                    ,pos.busi_table_cou -- 账单桌数
                    ,pos.actual_bill_money -- 账单收入
                    ,pos.bill_origin_money -- 账单原始收入
                    ,pos.person_cou -- 就餐人数
                    ,pos.bill_time --结账时间
                    ,pos.open_time --开台时间
                    ,COUNT(dish.pos_id) OVER (PARTITION BY dish.pos_id ) AS total_repeat_count -- 账单关联菜品时发散次数
            FROM    (
                        SELECT  *
                        FROM    edw_prd.dwd_trd_order_di
                        WHERE   ds BETWEEN '20230625' AND '20230831'
                        AND     dish_type = '4'
                        AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
                        AND     dish_code IN ('1000000190','1000000191')
                    ) dish
            INNER JOIN  (
                            SELECT  pos_id -- 账单id
                                    ,mbr_id -- 会员id
                                    ,busi_table_cou -- 账单桌数
                                    ,actual_bill_money -- 账单收入
                                    ,bill_origin_money -- 原始收入
                                    ,person_cou -- 就餐人数
                                    ,bill_time
                                    ,open_time
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds BETWEEN '20230625' AND '20230831'
                            AND     pay_status = '2'
                        ) pos
            ON      pos.pos_id = dish.pos_id
        ) main
INNER JOIN  (
                SELECT  mbr_id
                FROM    (
                            --新客
                            SELECT  DISTINCT mbr_id
                            FROM    edw_prd.dws_mbr_bill_df
                            WHERE   ds BETWEEN '20230625' AND '20230831'
                            AND     DATEDIFF(first_bill_time,TO_DATE(ds,'yyyymmdd'),'dd') = 0
                            UNION --6个月未消费
                            SELECT  DISTINCT mbr_id
                            FROM    edw_prd.dws_mbr_bill_df
                            WHERE   ds = '20230624'
                            AND     DATEDIFF(TO_DATE('20230624','yyyymmdd'),last_bill_time) >= 180
                        ) t
            ) tmp
ON      main.mbr_id = tmp.mbr_id
GROUP BY main.dish_code
;

