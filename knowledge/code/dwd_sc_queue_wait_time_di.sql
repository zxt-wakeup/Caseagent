--odps sql 
--********************************************************************--
--创建时间:2023-04-19 10:00:38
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


WITH 
q AS (
SELECT
a.ds
,b.day_of_week
,b.is_working_day
,b.is_tommorrow_working_day 
,a.store_code       
,a.market_type
,a.table_type_id
,a.orderby_number
,a.time_label
,a.data_create_time
,a.data_editor_time
,DATEDIFF(TO_DATE(data_editor_time,'yyyy-MM-dd hh:mi:ss'),TO_DATE(data_create_time,'yyyy-MM-dd hh:mi:ss'),'mi') AS wait_time
,a.cater_order_id 
FROM 
(
SELECT  ds
        ,store_code       
        ,number_status
        ,market_type
        ,table_type_id
        ,int(orderby_number) AS orderby_number
        ,data_create_time
        ,data_editor_time
        ,member_id 
        ,cater_order_id
        ,INT((HOUR(CAST(data_create_time AS DATETIME))*60 + MINUTE(CAST(data_create_time AS DATETIME)))/30) AS time_label        
FROM    edw_prd.dwd_trd_row_num_di --订餐排号表
WHERE  ds>= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyyMMdd'),-90,'dd'),'yyyyMMdd')
AND    ds<= ${bizdate} 
AND    number_status = 2
) a
LEFT JOIN 
(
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
edw_prd.dwd_trd_pos_bill_di
WHERE  ds>= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyyMMdd'),-90,'dd'),'yyyyMMdd')
AND    ds<= ${bizdate} 
GROUP BY mbr_id,ds
) c
ON c.mbr_id = a.member_id
AND c.ds = a.ds
) 
,qsc AS (
select
get_json_object(value,'$.properties.orderId') AS orderId,
get_json_object(value,'$.properties.waitNumber') as q_num,
get_json_object(value,'$.properties.tableType') as table_type_id,
GET_JSON_OBJECT(value,'$.properties.storeId') as storeId,
get_json_object(value,'$.time') as time,
get_json_object(value,'$.properties.timeQuantum') as market_type，
CONCAT(ys,ms,ds) AS ds
FROM  udi.src_shence_events_di 
WHERE 
CONCAT(ys,ms,ds) <= ${bizdate}
AND 
CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyyMMdd'),-90,'dd'),'yyyyMMdd')
AND  get_json_object(value,'$.event') = 'store_waitAfterEvent'
) 
--SELECT COUNT(*) FROM( --
SELECT 
q.ds
,q.day_of_week
,q.is_working_day
,q.is_tommorrow_working_day
,q.store_code
,q.market_type
,q.table_type_id
,q.orderby_number
,q.time_label
,t0.time
,q.data_create_time
,q.data_editor_time
,DATEDIFF(TO_DATE(q.data_editor_time,'yyyy-MM-dd hh:mi:ss'),TO_DATE(t0.time,'yyyy-MM-dd hh:mi:ss'),'mi') AS wait_time
,t0.q_num
FROM 
(
SELECT 
orderId
,ds
,storeId
,market_type
,table_type_id
,from_unixtime(CAST(time/1000 AS BIGINT)) AS time
,q_num
FROM 
qsc 
) t0
JOIN
(SELECT * FROM q WHERE q.cater_order_id IS NOT null) q  
ON 
q.cater_order_id = t0.orderId
WHERE 
q_num >= 0
--)--

















































