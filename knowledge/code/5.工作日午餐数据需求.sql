SELECT  main.dish_code AS 套餐编码
        ,MAX(main.dish_full_name) AS 套餐名称
        ,SUM(main.quantity) AS 套餐销量
        ,COUNT(DISTINCT main.mbr_id) AS 购买会员数
        ,SUM(main.quantity * main.dish_price) AS 销售额
        ,SUM(main.busi_table_cou) AS 桌数
        ,COUNT(DISTINCT main.pos_id) AS 引流桌数
        ,SUM(main.actual_bill_money / main.total_repeat_count) AS 引流金额
        ,SUM(main.actual_bill_money / main.total_repeat_count) / SUM(main.busi_table_cou / main.total_repeat_count) AS 桌均引流金额
        ,COUNT(DISTINCT 
              CASE    WHEN old.mbr_id IS NULL THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 拉新会员数
        ,COUNT(DISTINCT 
              CASE    WHEN old.mbr_id IS NULL THEN main.mbr_id
                      ELSE NULL
              END
        ) / COUNT(DISTINCT main.mbr_id) AS 拉新率
        ,COUNT(DISTINCT 
              CASE    WHEN activity.is_activating_mbr = 'Y' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 促活会员数
        ,COUNT(DISTINCT 
              CASE    WHEN activity.is_activating_mbr = 'Y' THEN main.mbr_id
                      ELSE NULL
              END
        ) / COUNT(DISTINCT main.mbr_id) AS 促活率
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_level_name = '红海' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 红海人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_level_name = '银海' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 银海人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_level_name = '金海' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 金海人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_level_name = '黑海' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 黑海人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_sex_name = '男' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 男生人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_sex_name = '女' THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 女生人数
        ,COUNT(DISTINCT 
              CASE    WHEN level.mbr_sex_name IS NULL THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 未填性别人数
        ,COUNT(DISTINCT 
              CASE    WHEN his1.mbr_id IS NULL THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 历史未有工作日午市消费会员数
        ,COUNT(DISTINCT main.pos_id) / COUNT(DISTINCT main.mbr_id) AS 工作日午市会员的平均就餐次数
        ,COUNT(DISTINCT 
              CASE    WHEN his2.mbr_id IS NULL THEN main.mbr_id
                      ELSE NULL
              END
        ) AS 历史未有工作日消费会员数
        ,SUM(
            CASE    WHEN main.person_cou = 1 THEN (bill_origin_money - (main.quantity * main.dish_price)) / total_repeat_count
                    ELSE 0
            END
        ) AS 1人就餐额外点单金额
        ,SUM(
            CASE    WHEN main.person_cou = 2 THEN (bill_origin_money - (main.quantity * main.dish_price)) / total_repeat_count
                    ELSE 0
            END
        ) AS 2人就餐额外点单金额
        ,SUM(
            CASE    WHEN main.person_cou = 3 THEN (bill_origin_money - (main.quantity * main.dish_price)) / total_repeat_count
                    ELSE 0
            END
        ) AS 3人就餐额外点单金额
        ,SUM(
            CASE    WHEN main.person_cou = 4 THEN (bill_origin_money - (main.quantity * main.dish_price)) / total_repeat_count
                    ELSE 0
            END
        ) AS 4人就餐额外点单金额
        ,SUM(
            CASE    WHEN main.person_cou >= 5 THEN (bill_origin_money - (main.quantity * main.dish_price)) / total_repeat_count
                    ELSE 0
            END
        ) AS 5人及以上就餐额外点单金额
        ,COUNT(DISTINCT 
              CASE    WHEN main.person_cou = 1 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 1人就餐账单数
        ,COUNT(DISTINCT 
              CASE    WHEN main.person_cou = 2 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 2人就餐账单数
        ,COUNT(DISTINCT 
              CASE    WHEN main.person_cou = 3 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 3人就餐账单数
        ,COUNT(DISTINCT 
              CASE    WHEN main.person_cou = 4 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 4人就餐账单数
        ,COUNT(DISTINCT 
              CASE    WHEN main.person_cou >= 5 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 5人就餐账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 < 60 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 就餐1h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 60
                          AND (
                                  UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)
                      ) / 60 < 90 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 就餐1_15h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 90
                          AND (
                                  UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)
                      ) / 60 < 120 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 就餐15_2h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 120 THEN main.pos_id
                      ELSE NULL
              END
        ) AS 就餐2h以上账单数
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
LEFT OUTER JOIN (
                    SELECT  DISTINCT mbr_id
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds < '20230625'
                    AND     pay_status = '2'
                ) old
ON      main.mbr_id = old.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id -- 会员id
                            ,mbr_level_name -- 会员等级
                            ,mbr_sex_name
                    FROM    cmdm.dim_mbr_basic
                    WHERE   ds = '20230831'
                ) level
ON      main.mbr_id = level.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,MAX(is_activating_mbr) AS is_activating_mbr
                    FROM    edw_prd.dws_mbr_store_bill_mi
                    WHERE   ms BETWEEN '202306' AND '202308'
                    GROUP BY mbr_id
                ) activity
ON      main.mbr_id = activity.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds < '20230625'
                    AND     pay_status = '2'
                    AND     time_slot IN ('10','11','12','13')
                    AND     ds IN (
                                SELECT  REPLACE(cur_day,'-','') AS ds
                                FROM    cmdm.dim_pub_day
                                WHERE   ys BETWEEN '2016' AND '2023'
                                AND     holiday_note = '工作日'
                            ) 
                    GROUP BY mbr_id
                ) his1
ON      main.mbr_id = his1.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds < '20230625'
                    AND     pay_status = '2' -- AND time_slot IN ('10','11','12','13')
                    AND     ds IN (
                                SELECT  REPLACE(cur_day,'-','') AS ds
                                FROM    cmdm.dim_pub_day
                                WHERE   ys BETWEEN '2016' AND '2023'
                                AND     holiday_note = '工作日'
                            ) 
                    GROUP BY mbr_id
                ) his2
ON      main.mbr_id = his2.mbr_id
GROUP BY main.dish_code
;

-- 历史未有工作日午市消费会员数 & 历史未有工作日消费会员数
WITH dish AS 
(
    SELECT  DISTINCT dish_code
            ,pos_id
    FROM    edw_prd.dwd_trd_order_di
    WHERE   ds < '20230625'
    AND     dish_type = '4'
    AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
    AND     dish_code IN ('1000000190','1000000191')
)
,mbr_dim AS 
(
    SELECT  mbr_id -- 会员id
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = '20230624'
)
SELECT  his1.dish_code
        ,COUNT(DISTINCT 
              CASE    WHEN his1.mbr_id IS NULL THEN mbr_dim.mbr_id
                      ELSE NULL
              END
        ) AS 历史未有工作日午市消费会员数
FROM    mbr_dim
LEFT JOIN   (
                SELECT  DISTINCT t1.pos_id
                        ,t2.dish_code
                        ,t1.mbr_id
                FROM    edw_prd.dwd_trd_pos_bill_di t1
                INNER JOIN dish t2
                ON      t1.pos_id = t2.pos_id
                WHERE   ds < '20230625'
                AND     pay_status = '2'
                AND     time_slot IN ('10','11','12','13')
                AND     ds IN (
                            SELECT  REPLACE(cur_day,'-','') AS ds
                            FROM    cmdm.dim_pub_day
                            WHERE   ys BETWEEN '2016' AND '2023'
                            AND     holiday_note = '工作日'
                        ) 
            ) his1
ON      mbr_dim.mbr_id = his1.mbr_id
GROUP BY his1.dish_code
;

WITH dish AS 
(
    SELECT  DISTINCT dish_code
            ,mbr_id
    FROM    edw_prd.dwd_trd_order_di
    WHERE   ds < '20230625'
    AND     dish_type = '4'
    AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
    AND     dish_code IN ('1000000190','1000000191')
)
,mbr_dim AS 
(
    SELECT  mbr_id -- 会员id
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = '20230624'
)
SELECT  his2.dish_code
        ,COUNT(DISTINCT 
              CASE    WHEN his2.mbr_id IS NULL THEN mbr_dim.mbr_id
                      ELSE NULL
              END
        ) AS 历史未有工作日消费会员数
FROM    mbr_dim
LEFT JOIN   (
                SELECT  DISTINCT t1.mbr_id
                        ,t2.dish_code
                FROM    edw_prd.dwd_trd_pos_bill_di t1
                INNER JOIN dish t2
                ON      t1.mbr_id = t2.mbr_id
                WHERE   ds < '20230625'
                AND     pay_status = '2' -- AND time_slot IN ('10','11','12','13')
                AND     ds IN (
                            SELECT  REPLACE(cur_day,'-','') AS ds
                            FROM    cmdm.dim_pub_day
                            WHERE   ys BETWEEN '2016' AND '2023'
                            AND     holiday_note = '工作日'
                        ) 
            ) his2
ON      mbr_dim.mbr_id = his2.mbr_id
GROUP BY his2.dish_code
;

-- by wenl
SELECT  AVG(工作日午市就餐次数)
FROM    (
            SELECT  mbr_id
                    ,COUNT(pos_id) AS 工作日午市就餐次数
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN '20230625' AND '20230831'
            AND     pay_status = '2'
            AND     time_slot IN ('10','11','12','13')
            AND     ds IN (
                        SELECT  REPLACE(cur_day,'-','') AS ds
                        FROM    cmdm.dim_pub_day
                        WHERE   ys BETWEEN '2016' AND '2023'
                        AND     holiday_note = '工作日'
                    ) 
            GROUP BY mbr_id
        ) 
;

-- Top20城市	对应省份	城市线级	套餐销量	销量占比
-- TOP100门店	大区	套餐销量	销量占比
SELECT  info.store_name AS 门店名称
        ,info.manager_region_name AS 大区经理
        ,SUM(main.套餐销量) AS 套餐销量
        ,SUM(main.套餐销量) / 69012 AS 销量占比
FROM    (
            SELECT  store_code
                    ,SUM(pay_quantity) AS 套餐销量
            FROM    edw_prd.dws_trd_dish_sale_shop_di
            WHERE   ds BETWEEN '20230625' AND '20230714'
            AND     dish_code IN ('1000000190','1000000191')
            GROUP BY store_code
        ) main
LEFT OUTER JOIN (
                    SELECT  store_code
                            ,store_name
                            ,manager_region_name
                    FROM    cmdm.dim_pub_store_basic
                    WHERE   ds = '20230714'
                ) info
ON      main.store_code = info.store_code
GROUP BY info.store_name
         ,info.manager_region_name
;

SELECT  SUM(pay_quantity) AS 套餐销量
FROM    edw_prd.dws_trd_dish_sale_shop_di
WHERE   ds BETWEEN '20230625' AND '20230714'
AND     dish_code IN ('1000000190','1000000191')
;

SELECT  COUNT(DISTINCT 
              CASE    WHEN t2.mbr_sex_name = '男' THEN t1.mbr_id
                      ELSE NULL
              END
) AS 男生人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_sex_name = '女' THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 女生人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_sex_name IS NULL THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 未填性别人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_level_name = '红海' THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 红海人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_level_name = '银海' THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 银海人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_level_name = '金海' THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 金海人数
        ,COUNT(DISTINCT 
              CASE    WHEN t2.mbr_level_name = '黑海' THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 黑海人数
        ,COUNT(DISTINCT CASE    WHEN t1.bill_counts = 1 THEN t1.mbr_id
                ELSE NULL
        END) AS 消费1次人数
        ,COUNT(DISTINCT CASE    WHEN t1.bill_counts = 2 THEN t1.mbr_id
                ELSE NULL
        END) AS 消费2次人数
        ,COUNT(DISTINCT CASE    WHEN t1.bill_counts = 3 THEN t1.mbr_id
                ELSE NULL
        END) AS 消费3次人数
        ,COUNT(DISTINCT CASE    WHEN t1.bill_counts = 4 THEN t1.mbr_id
                ELSE NULL
        END) AS 消费4次人数
        ,COUNT(DISTINCT CASE    WHEN t1.bill_counts = 5 THEN t1.mbr_id
                ELSE NULL
        END) AS 消费5次人数
        ,COUNT(DISTINCT 
              CASE    WHEN t1.bill_counts >= 6 THEN t1.mbr_id
                      ELSE NULL
              END
        ) AS 消费6次及以上人数
FROM    (
            -- 工作日午市消费数据
            SELECT  mbr_id
                    ,COUNT(pos_id) AS bill_counts -- 消费频次
                    ,CAST(AVG(person_cou) AS BIGINT) AS person_cou -- 消费人数
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN '20230625' AND '20230831'
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     time_slot IN ('10','11','12','13')
            AND     ds IN (
                        SELECT  REPLACE(cur_day,'-','') AS ds
                        FROM    cmdm.dim_pub_day
                        WHERE   ys BETWEEN '2016' AND '2023'
                        AND     holiday_note = '工作日'
                    ) 
            GROUP BY mbr_id
        ) t1
LEFT OUTER JOIN (
                    SELECT  mbr_id -- 会员id
                            ,mbr_level_name -- 会员等级
                            ,mbr_sex_name
                    FROM    cmdm.dim_mbr_basic
                    WHERE   ds = '20230831'
                ) t2
ON      t1.mbr_id = t2.mbr_id
;

SELECT  COUNT(CASE    WHEN person_cou = 1 THEN pos_id
        ELSE NULL
END) AS 1人就餐账单数
        ,COUNT(CASE    WHEN person_cou = 2 THEN pos_id
                ELSE NULL
        END) AS 2人就餐账单数
        ,COUNT(CASE    WHEN person_cou = 3 THEN pos_id
                ELSE NULL
        END) AS 3人就餐账单数
        ,COUNT(CASE    WHEN person_cou = 4 THEN pos_id
                ELSE NULL
        END) AS 4人就餐账单数
        ,COUNT(CASE    WHEN person_cou >= 5 THEN pos_id
                ELSE NULL
        END) AS 5人就餐账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 < 60 THEN POS_ID
                      ELSE NULL
              END
        ) AS 就餐1h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 60
                          AND (
                                  UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)
                      ) / 60 < 90 THEN POS_ID
                      ELSE NULL
              END
        ) AS 就餐1_15h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 90
                          AND (
                                  UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)
                      ) / 60 < 120 THEN POS_ID
                      ELSE NULL
              END
        ) AS 就餐15_2h账单数
        ,COUNT(
              CASE    WHEN (UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ） / 60 >= 120 THEN POS_ID
                      ELSE NULL
              END
        ) AS 就餐2h以上账单数
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN '20230625' AND '20230831'
AND     pay_status = '2'
AND     time_slot IN ('10','11','12','13')
AND     store_type = '大陆'
AND     ds IN (
            SELECT  REPLACE(cur_day,'-','') AS ds
            FROM    cmdm.dim_pub_day
            WHERE   ys = '2023'
            AND     holiday_note = '工作日'
        ) 
;

-- 工作日午餐时段经营数据				
-- 就餐总人数	经营桌数	总营业金额	桌均单	近三个月人均就餐频次
SELECT  SUM(person_cou) AS 就餐总人数
        ,SUM(busi_table_cou) AS 经营桌数
        ,SUM(actual_bill_money) AS 总营业额
        ,SUM(actual_bill_money) / SUM(busi_table_cou) AS 桌均单
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN '20230625' AND '20230831'
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     time_slot IN ('10','11','12','13')
            AND     ds IN (
                        SELECT  REPLACE(cur_day,'-','') AS ds
                        FROM    cmdm.dim_pub_day
                        WHERE   ys = '2023'
                        AND     holiday_note = '工作日'
                    ) 
        ) temp
;

SELECT  dish_code
        ,dish_name
        ,quantity
        ,ROW_NUMBER() OVER (ORDER BY quantity DESC ) AS rn1
        ,ROW_NUMBER() OVER (ORDER BY dish_rate DESC ) AS rn2
FROM    (
            SELECT  t2.dish_code
                    ,MAX(t2.dish_name) AS dish_name
                    ,SUM(t2.quantity) AS quantity
                    ,SUM(t2.quantity) / 11414916 AS dish_rate
            FROM    (
                        -- 工作日午餐时段
                        SELECT  pos_id
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN '20230625' AND '20230831'
                        AND     pay_status = '2'
                        AND     store_type = '大陆'
                        AND     time_slot IN ('10','11','12','13')
                        AND     ds IN (
                                    SELECT  REPLACE(cur_day,'-','') AS ds
                                    FROM    cmdm.dim_pub_day
                                    WHERE   ys BETWEEN '2016' AND '2023'
                                    AND     holiday_note = '工作日'
                                ) 
                    ) t1
            LEFT OUTER JOIN (
                                SELECT  *
                                FROM    edw_prd.dwd_trd_order_di
                                WHERE   ds BETWEEN '20230625' AND '20230831'
                                AND     dish_type IN ('1','3','4')
                                AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
                            ) t2
            ON      t1.pos_id = t2.pos_id
            GROUP BY t2.dish_code
        ) temp
;

SELECT  SUM(person_cou) AS 就餐总人数
        ,SUM(busi_table_cou) AS 经营桌数
        ,SUM(actual_bill_money) AS 总营业额
        ,SUM(actual_bill_money) / SUM(busi_table_cou) AS 桌均单 -- SELECT  AVG(total_bill_counts)
FROM    (
            SELECT  mbr_id
                    ,COUNT(pos_id) AS total_bill_counts
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) BETWEEN '202305' AND '202307'
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     time_slot IN ('10','11','12','13')
            AND     ds IN (
                        SELECT  REPLACE(cur_day,'-','') AS ds
                        FROM    cmdm.dim_pub_day
                        WHERE   ys = '2023'
                        AND     holiday_note = '工作日'
                    ) 
            GROUP BY mbr_id
        ) temp
;