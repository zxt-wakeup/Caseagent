
-- 2023年09月12日-2023年12月12日
-- 消费2次以上的客人有多少，占总消费人数比例？
-- by 门店，消费2次及以上人数，店总消费人数
CREATE TABLE UAT.tmp_wenl_chongqing_1_1213
LIFECYCLE 1 AS
WITH tmp AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds >= '20230912'
    AND     ds <= '20231212'
    AND     pay_status = 2
    AND     store_type = '大陆'
    AND     sales_mode = 1
    AND     busi_table_cou > 0
    AND     store_name IN ('重庆九店','重庆三十二店','重庆六店','重庆十店','重庆三店','重庆一店','重庆四店','重庆十一店','重庆二十三店','重庆五店','重庆二店','万州一店')
)
,tmp_2 AS 
(
    SELECT  store_name
            ,COUNT(DISTINCT mbr_id) 消费2次及以上人数
    FROM    (
                SELECT  store_name
                        ,mbr_id
                        ,COUNT(DISTINCT pos_id) AS cnt
                FROM    tmp
                GROUP BY store_name
                         ,mbr_id
                HAVING  cnt >= 2
            ) t
    GROUP BY store_name
)
,tmp_all AS 
(
    SELECT  store_name
            ,COUNT(DISTINCT mbr_id) AS 店总消费人数
    FROM    tmp
    GROUP BY store_name
)
SELECT  t1.store_name
        ,t2.消费2次及以上人数
        ,t1.店总消费人数
FROM    tmp_all t1
LEFT JOIN tmp_2 t2
ON      t1.store_name = t2.store_name
;



SELECT * FROM UAT.tmp_wenl_chongqing_1_1213;



-- 3、2023年1月1日-2023年11月30日 4个餐段消费人数以及4个餐段内就餐人数分布
DROP TABLE UAT.tmp_wenl_chongqing_1213
;

CREATE TABLE UAT.tmp_wenl_chongqing_1213
LIFECYCLE 1 AS
SELECT  store_name
        ,CASE   WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '0800' AND '1359' THEN '08:00-13:59'
                WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '1400' AND '1659' THEN '14:00-16:59'
                WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '1700' AND '2159' THEN '17:00-21:59'
                WHEN TO_CHAR(DATEADD(bill_time,-8,'hh'),'hhmi') BETWEEN '1400' AND '2359' THEN '22:00-07:59'
                ELSE NULL
        END AS bill_time_range
        ,person_cou 就餐人数
        ,COUNT(DISTINCT mbr_id) 消费人数
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230101'
AND     ds <= '20231130'
AND     pay_status = 2
AND     store_type = '大陆'
AND     sales_mode = 1
AND     busi_table_cou > 0
AND     store_name IN ('重庆九店','重庆三十二店','重庆六店','重庆十店','重庆三店','重庆一店','重庆四店','重庆十一店','重庆二十三店','重庆五店','重庆二店','万州一店')
GROUP BY store_name
         ,person_cou
         ,CASE   WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '0800' AND '1359' THEN '08:00-13:59'
                 WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '1400' AND '1659' THEN '14:00-16:59'
                 WHEN TO_CHAR(bill_time,'hhmi') BETWEEN '1700' AND '2159' THEN '17:00-21:59'
                 WHEN TO_CHAR(DATEADD(bill_time,-8,'hh'),'hhmi') BETWEEN '1400' AND '2359' THEN '22:00-07:59'
                 ELSE NULL
         END
;

SELECT  *
FROM    UAT.tmp_wenl_chongqing_1213
;