--odps sql 
--********************************************************************--
--创建时间:2023-08-05 12:42:13
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--18038
with mbr AS (
--购买人数
SELECT COUNT(DISTINCT member_id)
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
)

--1.0 夜宵卡购买频次
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/19300 AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
-- AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
)


--2.0非夜宵卡购买频次,当期购买的剩余的未购买，做为上个月的人数，及先搞最新月
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/COUNT(DISTINCT mbr_id) AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
-- AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id NOT IN 
(SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)
) 


--上个月这些人的消费频次：
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/2997936 AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
-- AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-02 23:59:59'
AND mbr_id  IN 
(
  SELECT mbr_id
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
-- AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id NOT IN 
(SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)  
)
) 


--消费两次以上的会员数
SELECT COUNT(*) AS 消费两次及以上会员数
FROM 
(
SELECT mbr_id,COUNT(bill_time) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
GROUP BY mbr_id
HAVING COUNT(bill_time) > 1
)


--复购单数
SELECT SUM(pos_cnt) AS 购买单数1
FROM 
(
SELECT mbr_id,COUNT(bill_time) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230715' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
GROUP BY mbr_id
HAVING COUNT(bill_time) > 1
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
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
) a
LEFT JOIN 
(
SELECT DISTINCT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND buy_time >= "2023-09-13 00:00:00"
-- AND status IN ("1","2")
) b  
ON a.member_id = b.member_id
WHERE b.member_id IS NOT NULL 



--全天对比夜间
SELECT COUNT(bill_time),COUNT(DISTINCT mbr_id),COUNT(bill_time)/COUNT(DISTINCT mbr_id) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230801' 
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
-- AND bill_time BETWEEN '2023-08-14 00:00:00' AND '2023-09-12 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-08-14 00:00:00"  AND "2023-09-12 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)












--夜宵卡提频分析：圈选本期购卡人数，对消费频次进行分析


----------------------------------------------------------------------------------------------------------------------------------------
--18038
with mbr AS (
--购买人数
SELECT COUNT(DISTINCT member_id)
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
)

--1.0 夜宵卡购买频次
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/37428 AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
-- AND bill_time BETWEEN '2023-06-15 00:00:00' AND '2023-07-14 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds =MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
)


--2.0非夜宵卡购买频次,当期购买的剩余的未购买，做为上个月的人数，及先搞最新月
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/COUNT(DISTINCT mbr_id) AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230701' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id NOT IN 
(SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)
) 


--上个月这些人的消费频次：
SELECT COUNT(mbr_id) AS 单数 , COUNT(DISTINCT mbr_id) AS 人数 , COUNT(mbr_id)/2976217 AS 频次
FROM 
(
SELECT mbr_id,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-06-15 00:00:00' AND '2023-07-14 23:59:59'
AND mbr_id  IN 
(
SELECT mbr_id
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230701' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
-- AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id NOT IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)  
)
) 


--消费两次以上的会员数
SELECT COUNT(*) AS 消费两次及以上会员数
FROM 
(
SELECT mbr_id,COUNT(bill_time) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230701' 
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
GROUP BY mbr_id
HAVING COUNT(bill_time) > 1
)

--复购单数
SELECT SUM(pos_cnt) AS 购买单数1
FROM 
(
SELECT mbr_id,COUNT(bill_time) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230701'
AND (TO_CHAR(bill_time,'HH:mi') >= '21:30' OR TO_CHAR(bill_time,'HH:mi') <= '07:59')
AND pay_status = '2' AND bill_origin_money > 0 
AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
) 
GROUP BY mbr_id
HAVING COUNT(bill_time) > 1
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
-- AND status IN ("1","2")
) b  
ON a.member_id = b.member_id
WHERE b.member_id IS NOT NULL 


--全天对比夜间
SELECT COUNT(bill_time),COUNT(DISTINCT mbr_id),COUNT(bill_time)/COUNT(DISTINCT mbr_id) AS pos_cnt 
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds >= '20230601' 
AND pay_status = '2' AND bill_origin_money > 0 
-- AND bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 23:59:59'
AND bill_time BETWEEN '2023-06-15 00:00:00' AND '2023-07-14 23:59:59'
AND mbr_id  IN 
(
SELECT member_id
FROM edw_prd.dwd_mbr_card_detail_df 
WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
AND card_name_type = "夜宵卡" 
AND (buy_time BETWEEN  "2023-07-15 00:00:00"  AND "2023-08-13 23:59:59")
AND (status = "2" OR status = "1")
GROUP BY member_id
)