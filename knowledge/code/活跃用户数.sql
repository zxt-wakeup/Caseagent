--odps sql 
--********************************************************************--
--创建时间:2023-06-21 17:27:37
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH t1 AS (
SELECT  *
FROM    (
            --1截止当前注册会员
            SELECT  ds
                    ,SUM(mbr_cnt) OVER (ORDER BY ds) AS acc_mbr_cnt
            FROM    (
                        SELECT  TO_CHAR(reg_time,'yyyymm') AS ds
                                ,COUNT(DISTINCT mbr_id) AS mbr_cnt
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic") --AND mbr_status_code = '0'
                        AND     reg_time IS NOT NULL
                        AND mbr_level_code IN ('1','2','3','4')
                        GROUP BY TO_CHAR(reg_time,'yyyymm') --,mbr_level_name
                    ) 
        ) 
WHERE   ds BETWEEN '201901' AND '202305'
)

, t2 AS (
--2活跃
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
))
WHERE rn = 1
)
GROUP BY SUBSTR(ds,1,6),mbr_level_name
) 


, t3 AS (
--3优惠总金额
SELECT 
SUBSTR(ds,1,6) AS ds 
,SUM(yh) AS yh
FROM 
(
SELECT  
mbr_id
,bill_origin_money - actual_bill_money AS yh
,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   
SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
AND pay_status = '2'
AND store_type = '大陆'
AND mbr_id IS NOT NULL
) 
GROUP BY SUBSTR(ds,1,6)
)


, t4 AS (
--4各等级消费桌数，会员收入，优惠总金额，
SELECT 
SUBSTR(a.ds,1,6) AS ds 
,mbr_level_name
,SUM(busi_table_cou) AS table_num
,SUM(actual_bill_money) AS actual_amt
,SUM(yh) AS yh
FROM 
(
SELECT  
mbr_id
,bill_origin_money - actual_bill_money AS yh
,busi_table_cou
,actual_bill_money
,ds
FROM  edw_prd.dwd_trd_pos_bill_di
WHERE   
SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
AND pay_status = '2'
AND store_type = '大陆'
AND mbr_id IS NOT NULL
) a 
JOIN 
(
SELECT
mbr_id
,mbr_level_name
,ds
FROM
cmdm.dim_mbr_basic
WHERE SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
AND mbr_status_code = '0' 
AND mbr_level_code IN ('1','2','3','4')
) b 
ON a.mbr_id = b.mbr_id
AND a.ds = b.ds 
GROUP BY mbr_level_name,SUBSTR(a.ds,1,6)
)


,t5 AS (
--5当期新注册会员数,并且有堂食的会员数
SELECT
a.ds
,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
,COUNT(DISTINCT if(b.mbr_id is NOT NULL,a.mbr_id,NULL)) AS have_cnt
FROM 
(
SELECT 
TO_CHAR(reg_time,'yyyymm') AS ds 
,mbr_id
FROM
cmdm.dim_mbr_basic
WHERE ds=MAX_PT("cmdm.dim_mbr_basic")
--AND mbr_status_code = '0'
AND mbr_level_code IN ('1','2','3','4')
AND reg_time IS NOT NULL 
AND TO_CHAR(reg_time,'yyyymm') BETWEEN '201901' AND '202305'
) a 
LEFT JOIN 
(
SELECT  
mbr_id
,SUBSTR(ds,1,6) AS ds 
FROM  edw_prd.dwd_trd_pos_bill_di
WHERE   
SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
AND pay_status = '2'
AND store_type = '大陆'
AND mbr_id IS NOT NULL
) b   
ON a.mbr_id = b.mbr_id
AND a.ds = b.ds
GROUP BY a.ds
) 


,t6 AS (
--当期调出活跃会员数
SELECT 
SUBSTR(ds,1,6) as ds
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
--当期最终状态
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
)
GROUP BY SUBSTR(ds,1,6)
HAVING  SUBSTR(ds,1,6) BETWEEN '201901' AND '202305'
)


SELECT 
t1.ds
,acc_mbr_cnt
,t4.mbr_level_name
,t2.pos_365
,t2.pos_180
,t2.pos_0
,t4.table_num
,t4.actual_amt
,t3.yh
,t4.yh
,t5.mbr_cnt
,t5.have_cnt
,t6.break_365
,t6.break_180
FROM 
t1
LEFT JOIN 
t3
ON t1.ds = t3.ds 
LEFT JOIN 
t4
ON  t1.ds = t4.ds
LEFT JOIN 
t5
ON  t1.ds = t5.ds
LEFT JOIN 
t6
ON  t1.ds = t6.ds
LEFT JOIN 
t2
ON  t1.ds = t2.ds 
AND t2.mbr_level_name = t4.mbr_level_name
ORDER BY  ds DESC , mbr_level_name