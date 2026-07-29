-- 最多most & 菜品
SELECT  *
FROM    alg_prd_dev.wl_1123_most_tb
LIMIT   100
;

DROP TABLE IF EXISTS alg_prd_dev.wl_1123_most_tb ;

CREATE TABLE alg_prd_dev.wl_1123_most_tb AS 
WITH t_pos AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds BETWEEN 20221231 AND 20240101 AND TO_CHAR(busi_date,'yyyy') = '2023' AND mbr_id IS NOT NULL AND mbr_id != '' AND store_type = '大陆' AND pay_status = 2 AND sales_mode = 1 AND busi_table_cou > 0 )
    ,t_order AS ( SELECT pos_id    --剔除退赠免
    ,dish_code
    ,REPLACE(REPLACE(dish_full_name,'(个)',''),'（个）','') AS dish_full_name
    ,quantity FROM edw_prd.dwd_trd_order_di WHERE ds BETWEEN 20221231 AND 20240101 AND NVL(dish_abnormal_status,'') NOT IN ('gift','freeCharge','retreat') AND dish_type IN (1,3) AND !( dish_name LIKE '%小料%' OR dish_name LIKE '%饮料%' OR dish_name LIKE '%清水%' OR dish_name LIKE '%看台%' OR dish_name LIKE '%免费%' )
)
SELECT  t2.mbr_id
        ,t3.most_store_name
        ,t4.most_dish_name
        ,t4.most_dish_num    -- 四季度
        ,MAX(
            IF(t5.quarter_type = 'Q1',t5.most_dish_name,NULL)
        ) AS Q1_most_dish_name
        ,MAX(
            IF(t5.quarter_type = 'Q2',t5.most_dish_name,NULL)
        ) AS Q2_most_dish_name
        ,MAX(
            IF(t5.quarter_type = 'Q3',t5.most_dish_name,NULL)
        ) AS Q3_most_dish_name
        ,MAX(
            IF(t5.quarter_type = 'Q4',t5.most_dish_name,NULL)
        ) AS Q4_most_dish_name
        ,t6.top5
        ,情人节_520_七夕均消费会员数
        ,会员生日消费人数
FROM  (
            SELECT  mbr_id
                    ,store_name AS most_store_name
            FROM    (
                        SELECT  mbr_id
                                ,store_name
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY cnt DESC ) AS rn1
                        FROM    (
                                    SELECT  mbr_id
                                            ,store_name
                                            ,COUNT(DISTINCT pos_id) AS cnt
                                    FROM    t_pos
                                    GROUP BY mbr_id
                                             ,store_name
                                ) t
                    ) t
            WHERE   rn1 = 1
        ) t3
        ,(
            --会员点击最多菜品名称	会员点击最多菜品名称数量
            SELECT  mbr_id
                    ,dish_name AS most_dish_name
                    ,dish_num AS most_dish_num
            FROM    (
                        SELECT  mbr_id
                                ,dish_full_name dish_name
                                ,dish_num
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY dish_num DESC ) AS rn1
                        FROM    (
                                    SELECT  t_pos.mbr_id
                                            ,t_order.dish_code
                                            ,t_order.dish_full_name
                                            ,SUM(quantity) AS dish_num
                                    FROM    t_pos
                                    LEFT JOIN t_order
                                    ON      t_pos.pos_id = t_order.pos_id
                                    GROUP BY t_pos.mbr_id
                                             ,t_order.dish_code    --按编码计数
                                             ,t_order.dish_full_name
                                ) t
                    ) t
            WHERE   rn1 = 1
        ) t4
        ,(
            --四个季度:会员点击最多菜品名称	会员点击最多菜品名称数量
            SELECT  mbr_id
                    ,quarter_type
                    ,dish_name AS most_dish_name
                    ,dish_num AS most_dish_num
            FROM    (
                        SELECT  mbr_id
                                ,quarter_type
                                ,dish_full_name dish_name
                                ,dish_num
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id,quarter_type ORDER BY dish_num DESC ) AS rn1
                        FROM    (
                                    SELECT  t_pos.mbr_id
                                            ,quarter_type
                                            ,t_order.dish_code
                                            ,t_order.dish_full_name
                                            ,SUM(quantity) AS dish_num
                                    FROM    (
                                                SELECT  *
                                                        ,CASE    WHEN TO_CHAR(busi_date,'yyyymm') BETWEEN '202301' AND '202303' THEN 'Q1'
                                                                 WHEN TO_CHAR(busi_date,'yyyymm') BETWEEN '202304' AND '202306' THEN 'Q2'
                                                                 WHEN TO_CHAR(busi_date,'yy`yymm') BETWEEN '202307' AND '202309' THEN 'Q3'
                                                                 WHEN TO_CHAR(busi_date,'yyyymm') BETWEEN '202310' AND '202312' THEN 'Q4' 
                                                         END AS quarter_type
                                                FROM    t_pos
                                            ) t_pos
                                    LEFT JOIN t_order
                                    ON      t_pos.pos_id = t_order.pos_id
                                    GROUP BY t_pos.mbr_id
                                             ,quarter_type
                                             ,t_order.dish_code    --按编码计数
                                             ,t_order.dish_full_name
                                ) t
                    ) t
            WHERE   rn1 = 1
        ) t5
        ,(
            --新品尝鲜过的top5
            SELECT  'A' id
                    ,'真香锅,捞派魔芋素“毛肚”,一口爆浆奶酪鱼条,海底捞咯吱咯吱贡菜丸子,藤椒味千丝牛肉' AS top5
        ) t6
        ,(
            --情人节_520_七夕均消费会员数 & 会员生日消费人数
            SELECT  'A' AS id
                    ,COUNT(
                        DISTINCT IF(
                            情人节是否消费 = 'Y' AND 520是否消费 = 'Y' AND 七夕是否消费 = 'Y'
                            ,mbr_id
                            ,NULL
                        )
                    ) 情人节_520_七夕均消费会员数
            FROM    (
                        SELECT  t1.mbr_id
                                ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230214,'Y',NULL)) 情人节是否消费
                                ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230520,'Y',NULL)) 520是否消费
                                ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230822,'Y',NULL)) 七夕是否消费
                        FROM    t_pos t1
                        GROUP BY t1.mbr_id
                    ) t
        ) t7
        ,(
            --在海底捞过生日
            SELECT  'A' AS id
                    ,COUNT(DISTINCT mbr_id) 会员生日消费人数
            FROM    (
                        SELECT  t1.mbr_id
                        FROM    t_pos t1 INNER
                        JOIN    (
                                    SELECT  mbr_id
                                            ,birthday_solar
                                    FROM    cmdm.dim_mbr_basic
                                    WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                                    AND     mbr_status_code = 0    -- AND     mbr_level_code IN (2,3,4)
                                ) t2
                        ON      t1.mbr_id = t2.mbr_id
                        WHERE   TO_CHAR(bill_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd')
                        UNION ALL
                        SELECT  t_pos.mbr_id
                        FROM    t_pos INNER
                        JOIN    (
                                    SELECT  *
                                    FROM    t_order
                                    WHERE   dish_full_name = '长寿面'
                                ) t2
                        ON      t_pos.pos_id = t2.pos_id
                    ) t
        ) t8
WHERE   t3.mbr_id = t4.mbr_id
AND     t3.mbr_id = t5.mbr_id
AND     t3.id = t6.id
AND     t3.id = t7.id
AND     t3.id = t8.id
GROUP BY t3.most_store_name
         ,t4.most_dish_name
         ,t4.most_dish_num
         ,t6.top5
         ,情人节_520_七夕均消费会员数
         ,会员生日消费人数
;
-- 排名
-- all 排名

SELECT  *
FROM    alg_prd_dev.wl_rk_20231123_tmp
WHERE   mbr_id = '1-15479015177'
LIMIT   100
;

CREATE TABLE alg_prd_dev.wl_rk_20231123_tmp LIFECYCLE 5 AS WITH t_pos AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds BETWEEN 20221231 AND 20240101 AND TO_CHAR(busi_date,'yyyy') = '2023' AND mbr_id IS NOT NULL AND mbr_id != '' AND store_type = '大陆' AND pay_status = 2 AND sales_mode = 1 AND busi_table_cou > 0 )
    ,mbr_num_total AS ( SELECT 'A' AS id
    ,COUNT(DISTINCT mbr_id) mbr_num_total FROM cmdm.dim_mbr_basic WHERE ds = MAX_PT('cmdm.dim_mbr_basic') AND mbr_status_code = 0 )
    ,tmp_rk AS ( SELECT mbr_id
    ,country_name
    ,province_name
    ,city_name
    ,SUM(actual_bill_money) AS sum_bill_money FROM t_pos t1 LEFT JOIN ( SELECT store_code ,country_name ,province_name ,city_name FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') ) t2 ON t1.store_code = t2.store_code GROUP BY mbr_id
    ,country_name
    ,province_name
    ,city_name
)    -- 全国
SELECT  '全国' AS rk_type
        ,mbr_id
        ,country_name
        ,country_name_rk
        ,mbr_num_total
        ,1 - ( country_name_rk / mbr_num_total ) rk_rate
FROM    (
            SELECT  mbr_id
                    ,country_name
                    ,ROW_NUMBER() OVER (PARTITION BY country_name ORDER BY sum_bill_money DESC ) country_name_rk
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,country_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,country_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id
UNION ALL    -- 省份
SELECT  '省份' AS rk_type
        ,mbr_id
        ,province_name
        ,province_name_rk
        ,mbr_num_total
        ,1 - ( province_name_rk / mbr_num_total ) rk_rate
FROM    (
            SELECT  mbr_id
                    ,province_name
                    ,ROW_NUMBER() OVER (PARTITION BY province_name ORDER BY sum_bill_money DESC ) province_name_rk
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,province_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,province_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id    -- 全国
UNION ALL
SELECT  '城市' AS rk_type
        ,mbr_id
        ,city_name
        ,city_name_rk
        ,mbr_num_total
        ,1 - ( city_name_rk / mbr_num_total ) rk_rate
FROM    (
            SELECT  mbr_id
                    ,city_name
                    ,ROW_NUMBER() OVER (PARTITION BY city_name ORDER BY sum_bill_money DESC ) city_name_rk
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,city_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,city_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id
;
-- 就餐人数

CREATE TABLE uds_dev.manual_person_cou LIFECYCLE 50 AS
SELECT  pos_id
        ,SUM(quantity) quantity
FROM    edw_prd.dwd_trd_order_di
WHERE   ds >= '20221231'
and     ( is_combo_detail IS NULL OR is_combo_detail = 'N' )    --剔除套餐明细数据
AND     dish_type IN ('1','3')
AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
AND     dish_name LIKE '%小料%'
GROUP BY pos_id
;















































