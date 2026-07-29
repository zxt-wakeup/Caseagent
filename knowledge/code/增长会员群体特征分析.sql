--odps sql 
--********************************************************************--
--创建时间:2023-06-28 16:07:40
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH mbr AS (
SELECT  mbr_id
        ,mbr_level_name
        ,ds
        ,reg_time
        ,CASE WHEN reg_time BETWEEN '2023-03-01 00:00:00' AND '2023-05-31 23:59:59' THEN '新会员'
        WHEN (reg_time BETWEEN '2022-12-01 00:00:00' AND '2022-12-31 23:59:59') OR (reg_time BETWEEN '2023-01-01 00:00:00' AND '2023-02-28 23:59:59') THEN '老会员'
        ELSE '沉淀会员' END AS mbr_tag
        ,TO_CHAR(birthday_solar,'mmdd') AS birthday
FROM    
cmdm.dim_mbr_basic
WHERE
ds = MAX_PT("cmdm.dim_mbr_basic")
AND      
mbr_status_code = '0'
)
,pos AS (
SELECT 
mbr_id
,COUNT(mbr_id) AS pos_cnt_0
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN  '20230301' AND '20230531'
AND     pay_status = '2'
AND     store_name LIKE '%北京%'
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id
)
,old1 AS (
SELECT 
mbr_id
,COUNT(mbr_id) AS pos_cnt_0
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN  '20221201' AND '20230228'
AND     pay_status = '2'
AND     store_name LIKE '%北京%'
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id
)
,old2 AS (
SELECT 
mbr_id
,COUNT(mbr_id) AS pos_cnt_0
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN  '20220301' AND '20220531'
AND     pay_status = '2'
AND     store_name LIKE '%北京%'
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id
)

--同比
--SELECT 
--a.mbr_tag
--,a.mbr_level_name
--,pos_avg 
--,if_birthday
--,if_birthday_db
--,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
--FROM 
--(
--SELECT
--a.mbr_tag
--,a.mbr_level_name
--,NVL(b.pos_cnt_0,0)/2 AS pos_avgg
--,CASE WHEN  NVL(b.pos_cnt_0,0)/2 >= 0 AND NVL(b.pos_cnt_0,0)/2 < 1 THEN '0-1次消费'
--      WHEN  NVL(b.pos_cnt_0,0)/2 >= 1 AND NVL(b.pos_cnt_0,0)/2 < 2 THEN '1-2次消费'
--      WHEN  NVL(b.pos_cnt_0,0)/2 >= 2 AND NVL(b.pos_cnt_0,0)/2 < 3 THEN '2-3次消费'
--      WHEN  NVL(b.pos_cnt_0,0)/2 >= 3 AND NVL(b.pos_cnt_0,0)/2 < 4 THEN '3-4次消费'
--      WHEN  NVL(b.pos_cnt_0,0)/2 >= 4 AND NVL(b.pos_cnt_0,0)/2 < 5 THEN '4-5次消费'
--      ELSE '5次及以上'
--      END AS pos_avg 
--,a.birthday
--,IF(birthday BETWEEN  '0301' AND '0531','是','否') AS if_birthday
--,IF(birthday BETWEEN  '0301' AND '0531','是','否') AS if_birthday_db
--,a.mbr_id
--,NVL(b.pos_cnt_0,0) AS pos_cnt_0
--,NVL(c.pos_cnt_0,0) AS pos_cnt_old
--FROM 
--mbr a   
--LEFT JOIN 
--pos b  
--ON a.mbr_id = b.mbr_id
--LEFT JOIN 
--old2 c  
--ON a.mbr_id = c.mbr_id  
--WHERE NVL(b.pos_cnt_0,0) > NVL(c.pos_cnt_0,0)
--) a 
--GROUP BY
--a.mbr_tag
--,a.mbr_level_name
--,pos_avg 
--,if_birthday
--,if_birthday_db
--ORDER BY a.mbr_tag,a.mbr_level_name,pos_avg 


--环比
SELECT 
a.mbr_tag
,a.mbr_level_name
,pos_avg 
,if_birthday
,if_birthday_db
,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
FROM 
(
SELECT
a.mbr_tag
,a.mbr_level_name
,NVL(b.pos_cnt_0,0)/2 AS pos_avgg
,CASE WHEN  NVL(b.pos_cnt_0,0)/2 >= 0 AND NVL(b.pos_cnt_0,0)/2 < 1 THEN '0-1次消费'
      WHEN  NVL(b.pos_cnt_0,0)/2 >= 1 AND NVL(b.pos_cnt_0,0)/2 < 2 THEN '1-2次消费'
      WHEN  NVL(b.pos_cnt_0,0)/2 >= 2 AND NVL(b.pos_cnt_0,0)/2 < 3 THEN '2-3次消费'
      WHEN  NVL(b.pos_cnt_0,0)/2 >= 3 AND NVL(b.pos_cnt_0,0)/2 < 4 THEN '3-4次消费'
      WHEN  NVL(b.pos_cnt_0,0)/2 >= 4 AND NVL(b.pos_cnt_0,0)/2 < 5 THEN '4-5次消费'
      ELSE '5次及以上'
      END AS pos_avg 
,birthday
,IF(birthday BETWEEN  '0301' AND '0531','是','否') AS if_birthday
,IF((birthday BETWEEN  '1201' AND '1231') OR (birthday BETWEEN  '0101' AND '0228') ,'是','否') AS if_birthday_db
,a.mbr_id
,NVL(b.pos_cnt_0,0) AS pos_cnt_0
,NVL(c.pos_cnt_0,0) AS pos_cnt_old
FROM 
mbr a   
LEFT JOIN 
pos b  
ON a.mbr_id = b.mbr_id
LEFT JOIN 
old1 c  
ON a.mbr_id = c.mbr_id
WHERE NVL(b.pos_cnt_0,0) > NVL(c.pos_cnt_0,0)
) a 
GROUP BY
a.mbr_tag
,a.mbr_level_name
,pos_avg 
,if_birthday
,if_birthday_db
ORDER BY a.mbr_tag,a.mbr_level_name,pos_avg