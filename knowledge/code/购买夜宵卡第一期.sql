--odps sql 
--********************************************************************--
--创建时间:2023-09-26 09:33:34
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--购卡人群，第一期
SELECT COUNT(distinct member_id ) AS mbr_cnt FROM (
SELECT member_id,TO_CHAR(buy_time,"yyyymmdd") AS buy_time
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
)


--购买前30天
SELECT
SUM(POS_CNT),
COUNT(member_id),
SUM(POS_CNT)/COUNT(member_id) 
FROM (
SELECT 
member_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.member_id = b.mbr_id
AND b.bill_time >= CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
AND b.bill_time <  buy_time 
GROUP BY member_id
)


--购买后30天
SELECT
SUM(POS_CNT),
COUNT(member_id),
SUM(POS_CNT)/COUNT(member_id) 
FROM (
SELECT 
member_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.member_id = b.mbr_id
AND b.bill_time < CAST(DATE_ADD(buy_time,30) AS DATETIME)
AND b.bill_time >=  buy_time
GROUP BY member_id
)


--购卡后30天内消费两次的人数
SELECT  COUNT(*)
FROM    (
            SELECT  member_id
                    ,COUNT(bill_time) AS POS_CNT
            FROM    (
                        SELECT  member_id
                                ,buy_time
                                ,CAST(DATE_ADD(buy_time,-30) AS DATETIME)
                        FROM    edw_prd.dwd_mbr_card_detail_df
                        WHERE   ds = MAX_PT("edw_prd.dwd_mbr_card_detail_df")
                        AND     card_name_type = "夜宵卡"
                        AND     (
                                    buy_time BETWEEN "2023-07-15 00:00:00" AND "2023-08-13 23:59:59"
                        )
                        AND     (
                                    status = "2"
                                    OR      status = "1"
                        )
                        GROUP BY member_id
                                 ,buy_time
                                 ,CAST(DATE_ADD(buy_time,-30) AS DATETIME)
                    ) a
            LEFT JOIN   (
                            --用夜宵卡的券
                            SELECT  mbr_id
                                    ,bill_time
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds >= '20230601'
                            AND     pay_status = '2'
                            AND     bill_origin_money > 0
                            AND     mbr_id IS NOT NULL
                            AND     pos_id IN (
SELECT  check_code
    FROM(
        SELECT coupon_no -- 券单号
                ,coupon_code -- 券码
                ,coupon_name -- 券名称
        FROM (
            SELECT coupon_no,coupon_code,coupon_name
            FROM  edw_prd.dwd_mbr_card_detail_df
            WHERE   ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df")
            AND     card_name_type = "夜宵卡"
        )t
        LATERAL VIEW EXPLODE(SPLIT(coupon_code,',')) t AS coupon_code 
    )main 
    LEFT OUTER JOIN(
        -- 券核销信息
        SELECT coupon_code -- 券码
                ,coupon_name -- 券名称
                ,verifi_time -- 券核销时间
                ,check_code -- 账单编号
                ,effective_start_time -- 有效期开始
                ,effective_end_time -- 有效期结束
        FROM edw_prd.dwd_mbr_new_coupon_record_df 
        WHERE ds = '${bizdate}'
            AND is_hx = 'Y'
    )coupon
    ON main.coupon_code = coupon.coupon_code
                                    ) 
                            GROUP BY mbr_id
                                     ,bill_time
                        ) b
            ON      a.member_id = b.mbr_id
            AND     b.bill_time <= CAST(DATE_ADD(buy_time,30) AS DATETIME)
            AND     b.bill_time >= buy_time
            GROUP BY member_id
            HAVING  COUNT(bill_time) >= 2
        ) 


--购卡后30天内复购单数
SELECT  SUM(POS_CNT)
FROM    (
            SELECT  member_id
                    ,COUNT(bill_time) AS POS_CNT
            FROM    (
                        SELECT  member_id
                                ,buy_time
                                ,CAST(DATE_ADD(buy_time,-30) AS DATETIME)
                        FROM    edw_prd.dwd_mbr_card_detail_df
                        WHERE   ds = MAX_PT("edw_prd.dwd_mbr_card_detail_df")
                        AND     card_name_type = "夜宵卡"
                        AND     (
                                    buy_time BETWEEN "2023-07-15 00:00:00" AND "2023-08-13 23:59:59"
                        )
                        AND     (
                                    status = "2"
                                    OR      status = "1"
                        )
                        GROUP BY member_id
                                 ,buy_time
                                 ,CAST(DATE_ADD(buy_time,-30) AS DATETIME)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,bill_time
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds >= '20230715'
                            AND     pay_status = '2'
                            AND     bill_origin_money > 0
                            AND     mbr_id IS NOT NULL
                        ) b
            ON      a.member_id = b.mbr_id
            AND     b.bill_time < CAST(DATE_ADD(buy_time,30) AS DATETIME)
            AND     b.bill_time >= buy_time
            GROUP BY member_id
            HAVING  COUNT(bill_time) >= 2
        ) 


--复购卡
SELECT 
DISTINCT a.member_id
FROM 
(
SELECT DISTINCT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
) a
LEFT JOIN 
(
SELECT DISTINCT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND buy_time >= "2023-08-13 00:00:00"
) b  
ON a.member_id = b.member_id
WHERE b.member_id IS NOT NULL 











































--非购卡人群，第一期
SELECT 
COUNT(distinct member_id ) AS mbr_cnt 
FROM 
(
SELECT mbr_id
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds BETWEEN  '20230715' AND "20230813"
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id NOT IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)
GROUP BY mbr_id
)


--非夜宵卡，购买前30天
SELECT
SUM(POS_CNT),
COUNT(mbr_id),
SUM(POS_CNT)/COUNT(mbr_id)
FROM (
SELECT 
a.mbr_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT mbr_id,min(bill_time) AS buy_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds BETWEEN  '20230715' AND "20230813"
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id NOT IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)
GROUP BY mbr_id
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.mbr_id = b.mbr_id
AND b.bill_time >= CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
AND b.bill_time <  buy_time 
GROUP BY a.mbr_id
)




--非夜宵卡，购买后30天
SELECT
SUM(POS_CNT),
COUNT(mbr_id),
SUM(POS_CNT)/COUNT(mbr_id)
FROM (
SELECT 
a.mbr_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT mbr_id,min(bill_time) AS buy_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds BETWEEN  '20230715' AND "20230813"
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id NOT IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)
GROUP BY mbr_id
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.mbr_id = b.mbr_id
AND b.bill_time < CAST(DATE_ADD(buy_time,30) AS DATETIME) 
AND b.bill_time >=  buy_time 
GROUP BY a.mbr_id
)












--全天段 购买前30天
SELECT
SUM(POS_CNT),
COUNT(member_id),
SUM(POS_CNT)/COUNT(member_id) 
FROM (
SELECT 
member_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.member_id = b.mbr_id
AND b.bill_time >= CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
AND b.bill_time <  buy_time 
GROUP BY member_id
)




--购买后30天
SELECT
SUM(POS_CNT),
COUNT(member_id),
SUM(POS_CNT)/COUNT(member_id) 
FROM (
SELECT 
member_id
,COUNT(bill_time) AS POS_CNT
FROM 
(
SELECT member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id,buy_time,CAST(DATE_ADD(buy_time,-30) AS DATETIME) 
) a   
LEFT JOIN 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND pay_status = '2' AND bill_origin_money > 0 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,bill_time
) b  
ON a.member_id = b.mbr_id
AND b.bill_time < CAST(DATE_ADD(buy_time,30) AS DATETIME)
AND b.bill_time >=  buy_time
GROUP BY member_id
)