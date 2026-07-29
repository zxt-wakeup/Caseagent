-- 触达量级

-- 累计金额   0100000057851364
SELECT * from cmdm.dim_mbr_basic where ds = MAX_PT('cmdm.dim_mbr_basic')
and mbr_level_code='4' and nick_name LIKE '%月半居士%'
;


-- pad
SELECT  customer_key AS mbr_id
        ,SUM(receipt_amt) AS total_receipt_amt
FROM    udi.ods_trade_order_main_di
WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
AND     customer_key = '0100000057851364'
GROUP BY customer_key
;


-- 累计表
SELECT  *
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
AND     mbr_id = '0100000057851364'
;


select SUM(actual_bill_money) from edw_prd.dwd_trd_pos_bill_di WHERE ds >0 and mbr_id='0100000057851364';



SELECT  *
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN 20221231 AND 20240101
            AND     TO_CHAR(busi_date,'yyyy') = '2023'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ''
            AND     store_type = '大陆'
            AND     pay_status = 2
            AND     sales_mode = 1
        ) pos
FULL JOIN   (
                SELECT  customer_key AS mbr_id
                        ,SUM(receipt_amt) AS total_receipt_amt
                FROM    udi.ods_trade_order_main_di
                WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
                GROUP BY customer_key
            ) 
ON      t1.mbr_id = t2.mbr_id
GROUP BY t1.mbr_id
;













SELECT  SUM(消费金额_实收)/COUNT(1) 
FROM    alg_prd_dev.wenl_2023_annual_1124_tmp
WHERE 消费次数_仅堂食 = 1;


SELECT  CASE    WHEN 消费次数_仅堂食 > 12 THEN '消费次数＞12'
                WHEN 消费次数_仅堂食 > 1 THEN '1＜消费次数≤12'
                WHEN 消费次数_仅堂食 <= 1 THEN '消费次数≤1'
        END
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY CASE   WHEN 消费次数_仅堂食 > 12 THEN '消费次数＞12'
        WHEN 消费次数_仅堂食 > 1 THEN '1＜消费次数≤12'
        WHEN 消费次数_仅堂食 <= 1 THEN '消费次数≤1'
END
;

SELECT  CASE    WHEN 平均就餐人数 > 4 THEN '111'
                WHEN 平均就餐人数 >= 2 THEN '222'
                WHEN 平均就餐人数 < 2 THEN '333'
        END
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY CASE   WHEN 平均就餐人数 > 4 THEN '111'
        WHEN 平均就餐人数 >= 2 THEN '222'
        WHEN 平均就餐人数 < 2 THEN '333'
END
;

SELECT  CASE    WHEN 消费省份数 >= 3 THEN '111'
                WHEN 消费省份数 < 3 THEN '222'
        END
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY CASE   WHEN 消费省份数 >= 3 THEN '111'
        WHEN 消费省份数 < 3 THEN '222'
END
;

SELECT  CASE    WHEN 消费城市数 < 2 THEN '111'
        END
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY CASE   WHEN 消费城市数 < 2 THEN '111'
END
;

SELECT  CASE    WHEN 最高一次消费金额 > 1000 THEN '111'
                WHEN 最高一次消费金额 > 500 THEN '222'
                WHEN 最高一次消费金额 <= 500 THEN '333'
        END
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY CASE   WHEN 最高一次消费金额 > 1000 THEN '111'
        WHEN 最高一次消费金额 > 500 THEN '222'
        WHEN 最高一次消费金额 <= 500 THEN '333'
END
;

SELECT  最晚消费时间段
        ,COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
GROUP BY 最晚消费时间段
;

SELECT  COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
WHERE   情人节_520_七夕均有消费 = 'Y'
;

SELECT  COUNT(DISTINCT mbr_id)
FROM    wenl_2023_annual_1124_tmp
WHERE   生日是否消费 = 'Y'
;






CREATE TABLE wenl_2023_annual_1124_tmp
LIFECYCLE 5 AS
WITH pos_tb AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    AND     TO_CHAR(busi_date,'yyyymmdd') BETWEEN 20230101 AND 20231231
    AND     mbr_id IS NOT NULL
    AND     mbr_id != ''
    AND     store_type = '大陆'
    AND     pay_status = 2
    AND     sales_mode = 1
    AND     busi_table_cou > 0
)SELECT  'A' AS id
        ,t1.mbr_id
        ,COUNT(DISTINCT pos_id) AS 消费次数_仅堂食
        ,SUM(actual_bill_money) AS 消费金额_实收
        ,MAX(actual_bill_money) AS 最高一次消费金额
        ,SUM(t4.quantity) / COUNT(DISTINCT pos_id) AS 平均就餐人数
        ,COUNT(DISTINCT t2.province_name) AS 消费省份数
        ,COUNT(DISTINCT t2.city_name) AS 消费城市数
        ,COUNT(DISTINCT t2.store_code) AS 消费门店数
        ,CONCAT_WS(',',COLLECT_SET(t2.city_name)) AS city_name_array
        ,MAX(
            IF(TO_CHAR(bill_time,'yyyymmdd') = 20230214
            AND     TO_CHAR(bill_time,'yyyymmdd') = 20230520
            AND     TO_CHAR(bill_time,'yyyymmdd') = 20230822,'Y',NULL)
        ) 情人节_520_七夕均有消费
        ,MAX(
            IF(TO_CHAR(bill_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd'),'Y',NULL)
        ) 生日是否消费
        ,MAX(t5.latest_bill_time) 最晚消费时间
        ,MAX(t5.bill_time_range) 最晚消费时间段
        ,MAX(t6.range_pos_num) 消费时间段内的消费次数
FROM    pos_tb t1
INNER JOIN  (
                SELECT  mbr_id
                        ,birthday_solar
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                AND     mbr_status_code = 0 -- AND     mbr_level_code IN (2,3,4)
            ) t2
ON      t1.mbr_id = t2.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT store_code
                        ,city_name
                        ,province_name
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) t2
ON      t1.store_code = t2.store_code
LEFT JOIN   (
                SELECT  DISTINCT pos_id pos_id_1
                        ,quantity
                FROM    uds_dev.manual_person_cou
            ) t4
ON      t1.pos_id = t4.pos_id_1
LEFT JOIN   (
                SELECT  mbr_id
                        ,CASE   WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359'
                                    OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00'
                                WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30'
                                ELSE NULL
                        END AS bill_time_range
                        ,bill_time AS latest_bill_time
                FROM    (
                            SELECT  mbr_id
                                    ,bill_time
                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmiss') DESC ) AS rn1
                            FROM    pos_tb
                        ) t1
                WHERE   rn1 = 1
            ) t5
ON      t1.mbr_id = t5.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,COUNT(DISTINCT pos_id) range_pos_num
                FROM    pos_tb
                WHERE   TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '2359'
                OR      TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000'
                GROUP BY mbr_id
            ) t6
ON      t1.mbr_id = t6.mbr_id
GROUP BY t1.mbr_id
;