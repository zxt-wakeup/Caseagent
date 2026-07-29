--odps sql 
--********************************************************************--
--创建时间:2023-06-22 14:44:29
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--活跃
SELECT 
SUBSTR(ds,1,6) AS ds 
,mbr_level_name
,COUNT(DISTINCT IF(activity_1 = '近一年有消费',mbr_id,NULL)) AS pos_365
,COUNT(DISTINCT IF(activity_2 = '近6个月有消费',mbr_id,NULL)) AS pos_180
,COUNT(DISTINCT IF(activity_3 = '当期消费',mbr_id,NULL)) AS pos_0
FROM 
(
SELECT 
ds,mbr_id,mbr_level_name,activity_1,activity_2,activity_3
FROM 
(
SELECT 
ds
,mbr_id
,mbr_level_name
,CASE WHEN DATEDIFF(TO_DATE(ds ,'yyyymmdd'),last_bill_time,'dd') <= 365 THEN '近一年有消费'
      ELSE '0' END AS activity_1
,CASE WHEN DATEDIFF(TO_DATE(ds ,'yyyymmdd'),last_bill_time,'dd') <= 180 THEN '近6个月有消费'
      ELSE '0' END AS activity_2
,CASE WHEN SUBSTR(ds,1,6) = TO_CHAR(last_bill_time,'yyyymm') THEN '当期消费'
      ELSE '0' END AS activity_3
,ROW_NUMBER() OVER(PARTITION BY mbr_id,SUBSTR(ds,1,6) ORDER BY ds DESC ) AS rn
FROM 
(
SELECT  
a.ds
,a.mbr_id
,mbr_level_name
,MAX(b.bill_time)OVER (PARTITION BY a.mbr_id ORDER BY a.ds) AS last_bill_time
FROM 
(
SELECT  mbr_id
        ,mbr_level_name
        ,ds
FROM    cmdm.dim_mbr_basic
WHERE   ds > 0
and     mbr_status_code = '0'
AND     mbr_level_code IN ('1','2','3','4')
) a 
LEFT JOIN 
(
SELECT  mbr_id
        ,bill_time
        ,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds > 0
AND     mbr_id IS NOT NULL
AND     pay_status = '2'
and     (is_empl_dining = 0 OR discount_rate > 80)
) b   
ON a.mbr_id = b.mbr_id AND a.ds = b.ds
)
WHERE SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
)
WHERE rn = 1
)
GROUP BY SUBSTR(ds,1,6),mbr_level_name

;







--2掉出活跃

SELECT 
SUBSTR(ds,1,6)
,COUNT(DISTINCT  CASE WHEN activity_1 = '0' AND before_activity_1 != '0' THEN mbr_id ELSE NULL  END ) AS break_365
,COUNT(DISTINCT  CASE WHEN activity_2 = '0' AND before_activity_2 != '0' THEN mbr_id ELSE NULL  END ) AS break_180
FROM 
(
SELECT 
ds
,mbr_id
,activity_1
,LAG(activity_1,1) OVER(PARTITION BY mbr_id ORDER BY ds) AS before_activity_1
,activity_2
,LAG(activity_2,1) OVER(PARTITION BY mbr_id ORDER BY ds) AS before_activity_2
FROM 
(
SELECT 
ds,mbr_id,mbr_level_name,activity_1,activity_2,activity_3
FROM 
(
SELECT 
ds
,mbr_id
,mbr_level_name
,CASE WHEN DATEDIFF(TO_DATE(ds ,'yyyymmdd'),last_bill_time,'dd') <= 365 THEN '近一年有消费'
      ELSE '0' END AS activity_1
,CASE WHEN DATEDIFF(TO_DATE(ds ,'yyyymmdd'),last_bill_time,'dd') <= 180 THEN '近6个月有消费'
      ELSE '0' END AS activity_2
,CASE WHEN SUBSTR(ds,1,6) = TO_CHAR(last_bill_time,'yyyymm') THEN '当期消费'
      ELSE '0' END AS activity_3
,ROW_NUMBER() OVER(PARTITION BY mbr_id,SUBSTR(ds,1,6) ORDER BY ds DESC ) AS rn
FROM 
(
SELECT  
a.ds
,a.mbr_id
,mbr_level_name
,MAX(b.bill_time)OVER (PARTITION BY a.mbr_id ORDER BY a.ds) AS last_bill_time
FROM 
(
SELECT  mbr_id
        ,mbr_level_name
        ,ds
FROM    cmdm.dim_mbr_basic
WHERE   ds > 0
and     mbr_status_code = '0'
AND     mbr_level_code IN ('1','2','3','4')
) a 
LEFT JOIN 
(
SELECT  mbr_id
        ,bill_time
        ,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds > 0
AND     mbr_id IS NOT NULL
AND     pay_status = '2'
and     (is_empl_dining = 0 OR discount_rate > 80)
) b   
ON a.mbr_id = b.mbr_id AND a.ds = b.ds
)
)
WHERE rn = 1
)
WHERE SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
)
GROUP BY SUBSTR(ds,1,6)
