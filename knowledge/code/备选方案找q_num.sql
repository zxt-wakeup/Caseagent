--odps sql 
--********************************************************************--
--创建时间:2023-05-09 18:29:23
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--odps sql 
--********************************************************************--
--创建时间:2023-04-21 11:16:40
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;



WITH q AS (
--1.0特征工程
SELECT
a.ds
,b.day_of_week
,b.is_working_day
,b.is_tommorrow_working_day 
,a.store_code       
--,a.number_status
,a.market_type
,a.table_type_id
,a.orderby_number
,CASE --每半个小时给个时间标签
WHEN  SUBSTR(data_create_time,12) >= '00:00:00' AND SUBSTR(data_create_time,12) < '00:30:00'  THEN 1
WHEN  SUBSTR(data_create_time,12) >= '00:30:00' AND SUBSTR(data_create_time,12) < '01:00:00'  THEN 2
WHEN  SUBSTR(data_create_time,12) >= '01:00:00' AND SUBSTR(data_create_time,12) < '01:30:00'  THEN 3
WHEN  SUBSTR(data_create_time,12) >= '01:30:00' AND SUBSTR(data_create_time,12) < '02:00:00'  THEN 4
WHEN  SUBSTR(data_create_time,12) >= '02:00:00' AND SUBSTR(data_create_time,12) < '02:30:00'  THEN 5
WHEN  SUBSTR(data_create_time,12) >= '02:30:00' AND SUBSTR(data_create_time,12) < '03:00:00'  THEN 6
WHEN  SUBSTR(data_create_time,12) >= '03:00:00' AND SUBSTR(data_create_time,12) < '03:30:00'  THEN 7
WHEN  SUBSTR(data_create_time,12) >= '03:30:00' AND SUBSTR(data_create_time,12) < '04:00:00'  THEN 8
WHEN  SUBSTR(data_create_time,12) >= '04:00:00' AND SUBSTR(data_create_time,12) < '04:30:00'  THEN 9
WHEN  SUBSTR(data_create_time,12) >= '04:30:00' AND SUBSTR(data_create_time,12) < '05:00:00'  THEN 10
WHEN  SUBSTR(data_create_time,12) >= '05:00:00' AND SUBSTR(data_create_time,12) < '05:30:00'  THEN 11
WHEN  SUBSTR(data_create_time,12) >= '05:30:00' AND SUBSTR(data_create_time,12) < '06:00:00'  THEN 12
WHEN  SUBSTR(data_create_time,12) >= '06:00:00' AND SUBSTR(data_create_time,12) < '06:30:00'  THEN 13
WHEN  SUBSTR(data_create_time,12) >= '06:30:00' AND SUBSTR(data_create_time,12) < '07:00:00'  THEN 14
WHEN  SUBSTR(data_create_time,12) >= '07:00:00' AND SUBSTR(data_create_time,12) < '07:30:00'  THEN 15
WHEN  SUBSTR(data_create_time,12) >= '07:30:00' AND SUBSTR(data_create_time,12) < '08:00:00'  THEN 16
WHEN  SUBSTR(data_create_time,12) >= '08:00:00' AND SUBSTR(data_create_time,12) < '08:30:00'  THEN 17
WHEN  SUBSTR(data_create_time,12) >= '08:30:00' AND SUBSTR(data_create_time,12) < '09:00:00'  THEN 18
WHEN  SUBSTR(data_create_time,12) >= '09:00:00' AND SUBSTR(data_create_time,12) < '09:30:00'  THEN 19
WHEN  SUBSTR(data_create_time,12) >= '09:30:00' AND SUBSTR(data_create_time,12) < '10:00:00'  THEN 20
WHEN  SUBSTR(data_create_time,12) >= '10:00:00' AND SUBSTR(data_create_time,12) < '10:30:00'  THEN 21
WHEN  SUBSTR(data_create_time,12) >= '10:30:00' AND SUBSTR(data_create_time,12) < '11:00:00'  THEN 22
WHEN  SUBSTR(data_create_time,12) >= '11:00:00' AND SUBSTR(data_create_time,12) < '11:30:00'  THEN 23
WHEN  SUBSTR(data_create_time,12) >= '11:30:00' AND SUBSTR(data_create_time,12) < '12:00:00'  THEN 24
WHEN  SUBSTR(data_create_time,12) >= '12:00:00' AND SUBSTR(data_create_time,12) < '12:30:00'  THEN 25
WHEN  SUBSTR(data_create_time,12) >= '12:30:00' AND SUBSTR(data_create_time,12) < '13:00:00'  THEN 26
WHEN  SUBSTR(data_create_time,12) >= '13:00:00' AND SUBSTR(data_create_time,12) < '13:30:00'  THEN 27
WHEN  SUBSTR(data_create_time,12) >= '13:30:00' AND SUBSTR(data_create_time,12) < '14:00:00'  THEN 28
WHEN  SUBSTR(data_create_time,12) >= '14:00:00' AND SUBSTR(data_create_time,12) < '14:30:00'  THEN 29
WHEN  SUBSTR(data_create_time,12) >= '14:30:00' AND SUBSTR(data_create_time,12) < '15:00:00'  THEN 30
WHEN  SUBSTR(data_create_time,12) >= '15:00:00' AND SUBSTR(data_create_time,12) < '15:30:00'  THEN 31
WHEN  SUBSTR(data_create_time,12) >= '15:30:00' AND SUBSTR(data_create_time,12) < '16:00:00'  THEN 32
WHEN  SUBSTR(data_create_time,12) >= '16:00:00' AND SUBSTR(data_create_time,12) < '16:30:00'  THEN 33
WHEN  SUBSTR(data_create_time,12) >= '16:30:00' AND SUBSTR(data_create_time,12) < '17:00:00'  THEN 34
WHEN  SUBSTR(data_create_time,12) >= '17:00:00' AND SUBSTR(data_create_time,12) < '17:30:00'  THEN 35
WHEN  SUBSTR(data_create_time,12) >= '17:30:00' AND SUBSTR(data_create_time,12) < '18:00:00'  THEN 36
WHEN  SUBSTR(data_create_time,12) >= '18:00:00' AND SUBSTR(data_create_time,12) < '18:30:00'  THEN 37
WHEN  SUBSTR(data_create_time,12) >= '18:30:00' AND SUBSTR(data_create_time,12) < '19:00:00'  THEN 38
WHEN  SUBSTR(data_create_time,12) >= '19:00:00' AND SUBSTR(data_create_time,12) < '19:30:00'  THEN 39
WHEN  SUBSTR(data_create_time,12) >= '19:30:00' AND SUBSTR(data_create_time,12) < '20:00:00'  THEN 40
WHEN  SUBSTR(data_create_time,12) >= '20:00:00' AND SUBSTR(data_create_time,12) < '20:30:00'  THEN 41
WHEN  SUBSTR(data_create_time,12) >= '20:30:00' AND SUBSTR(data_create_time,12) < '21:00:00'  THEN 42
WHEN  SUBSTR(data_create_time,12) >= '21:00:00' AND SUBSTR(data_create_time,12) < '21:30:00'  THEN 43
WHEN  SUBSTR(data_create_time,12) >= '21:30:00' AND SUBSTR(data_create_time,12) < '22:00:00'  THEN 44
WHEN  SUBSTR(data_create_time,12) >= '22:00:00' AND SUBSTR(data_create_time,12) < '22:30:00'  THEN 45
WHEN  SUBSTR(data_create_time,12) >= '22:30:00' AND SUBSTR(data_create_time,12) < '23:00:00'  THEN 46
WHEN  SUBSTR(data_create_time,12) >= '23:00:00' AND SUBSTR(data_create_time,12) < '23:30:00'  THEN 47
WHEN  SUBSTR(data_create_time,12) >= '23:30:00' AND SUBSTR(data_create_time,12) < '00:00:00'  THEN 48
ELSE  0 
END AS time_label
,a.data_create_time
,a.data_editor_time
,DATEDIFF(TO_DATE(data_editor_time,'yyyy-MM-dd hh:mi:ss'),TO_DATE(data_create_time,'yyyy-MM-dd hh:mi:ss'),'mi') AS wait_time
FROM 
(
--1.0排号特征
SELECT  ds
        ,store_code       
        ,number_status
        ,market_type
        ,table_type_id
        ,int(orderby_number) AS orderby_number
        ,data_create_time
        ,data_editor_time
        ,member_id        
FROM    edw_prd.dwd_trd_row_num_di --订餐排号表
--WHERE   ds = ${bizdate} 
WHERE    ds>= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyyMMdd'),-90,'dd'),'yyyyMMdd')
AND    ds<= ${bizdate} 
AND    number_status = 2
AND    data_editor_time IS NOT NULL  
AND    data_create_time IS NOT NULL
) a
LEFT JOIN 
(
--2.0时间特征
SELECT  a.*
        ,b.is_working_day AS is_tommorrow_working_day
FROM    (
            SELECT  DATE_FORMAT(date_time,'yyyyMMdd') AS ds
                    ,DATE_FORMAT(DATE_ADD(date_time,1),'yyyyMMdd') AS tomorrow
                    ,day_of_week
                    ,is_working_day
                    ,holiday_type
                    ,other_holiday_type
            FROM    cmdm.dim_date_ya
        ) a
JOIN    (
            SELECT  DATE_FORMAT(date_time,'yyyyMMdd') AS ds
                    ,day_of_week
                    ,is_working_day
                    ,holiday_type
                    ,other_holiday_type
            FROM    cmdm.dim_date_ya
        ) b
ON      a.tomorrow = b.ds
) b
ON 
b.ds = a.ds
JOIN 
(
SELECT 
mbr_id
,ds
FROM 
edw_prd.dwd_trd_pos_bill_di --订单表,取有效交集
WHERE    ds>= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyyMMdd'),-90,'dd'),'yyyyMMdd')
AND    ds<= ${bizdate} 
) c
ON c.mbr_id = a.member_id
AND c.ds = a.ds
) ------------------------------------------------------------------------------------------------
--SELECT COUNT(*) FROM (--
SELECT 
ds
,day_of_week
,is_working_day
,is_tommorrow_working_day 
,store_code       
,market_type
,table_type_id
,orderby_number
,time_label
,data_create_time
,data_editor_time
,wait_time
,sum(amount) AS q_num
FROM 
(
SELECT 
a.ds
,a.day_of_week
,a.is_working_day
,a.is_tommorrow_working_day 
,a.store_code       
,a.market_type
,a.table_type_id
,a.orderby_number
,a.time_label
,a.data_create_time
,a.data_editor_time
,b.data_editor_time AS bdata_editor_time 
,a.wait_time
,CASE WHEN cast( b.data_editor_time AS timestamp )  > cast( a.data_create_time AS timestamp ) AND cast( b.data_editor_time AS timestamp ) < cast( a.data_editor_time AS timestamp ) THEN 1 ELSE 0
END AS amount
FROM 
q a
LEFT JOIN 
q b
ON 
b.ds = a.ds
AND  b.store_code  = a.store_code 
AND  b.market_type  = a.market_type 
AND  b.table_type_id  = a.table_type_id 
) d
GROUP BY 
ds
,day_of_week
,is_working_day
,is_tommorrow_working_day 
,store_code       
,market_type
,table_type_id
,orderby_number
,time_label
,data_create_time
,data_editor_time
,wait_time
--)--

