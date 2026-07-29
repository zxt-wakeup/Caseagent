--odps sql 
--********************************************************************--
--创建时间:2023-04-23 10:55:21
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

--DROP TABLE alg_prd_dev.ods_queue_test_df ;

--CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_queue_test_df
--(
--    xh STRING 
--    ,date STRING 
--    ,group  STRING 
--    ,store_name STRING 
--    ,market_type STRING
--    ,table_type_id STRING
--    ,cell_time STRING
--    ,orderby_number STRING
--    ,current_call_number STRING
--    ,q_num STRING
--    ,real_wait_time STRING
--    ,yugu_wait_time STRING
--    ,remarks STRING
--)
--COMMENT '门店等位预估表'
--PARTITIONED BY ( ds STRING COMMENT '分区');

CREATE TABLE A AS 

WITH tb AS 
(
SELECT 
REPLACE (REPLACE (REPLACE(txzt_text,'[',''),']',''),"'",'')  AS txzt_text
FROM 
alg_prd.src_queue_test_df
WHERE ds='20230422'
)
,tb2 AS ( 
SELECT  TRIM(SPLIT_PART(txzt_text,',',1)) AS xh
      ,TRIM(split_part(txzt_text,',',2))  AS date
      ,TRIM(split_part(txzt_text,',',3))  AS group
      ,TRIM(split_part(txzt_text,',',4))  AS store_name
      ,TRIM(split_part(txzt_text,',',5))  AS market_type
      ,TRIM(split_part(txzt_text,',',6))  AS table_type_id
      ,TRIM(split_part(txzt_text,',',7))  AS cell_time
      ,TRIM(split_part(txzt_text,',',8))  AS orderby_number
      ,TRIM(split_part(txzt_text,',',9))  AS current_call_number
      ,TRIM(split_part(txzt_text,',',10))  AS q_num
      ,TRIM(split_part(txzt_text,',',11))  AS real_wait_time
      ,TRIM(split_part(txzt_text,',',12))  AS yugu_wait_time
      ,TRIM(split_part(txzt_text,',',13))  AS remarks
FROM tb
WHERE TRIM(split_part(txzt_text,',',11)) != -1
)
--INSERT OVERWRITE TABLE alg_prd.ods_queue_test_df PARTITION (ds = '${bizdate}')
SELECT 
REPLACE(date,'-','') AS ds 
,a.store_code
,CASE WHEN market_type = '午市' THEN 1
WHEN market_type = '晚市' THEN 2
ELSE 3 END AS market_type
,CASE WHEN table_type_id = '小桌' THEN 1
WHEN table_type_id = '中桌' THEN 2
ELSE 3 END AS table_type_id
,orderby_number
,b.day_of_week
,b.is_working_day
,b.is_tommorrow_working_day 
,q_num
,CASE
--WHEN  CONCAT(cell_time,":00")  >= '19:00:00' AND cell_time < '20:30:00'  THEN 1
WHEN  CONCAT(cell_time,":00") >= '00:00:00' AND CONCAT(cell_time,":00") < '00:30:00'  THEN 1
WHEN  CONCAT(cell_time,":00") >= '00:30:00' AND CONCAT(cell_time,":00") < '01:00:00'  THEN 2
WHEN  CONCAT(cell_time,":00") >= '01:00:00' AND CONCAT(cell_time,":00") < '01:30:00'  THEN 3
WHEN  CONCAT(cell_time,":00") >= '01:30:00' AND CONCAT(cell_time,":00") < '02:00:00'  THEN 4
WHEN  CONCAT(cell_time,":00") >= '02:00:00' AND CONCAT(cell_time,":00") < '02:30:00'  THEN 5
WHEN  CONCAT(cell_time,":00") >= '02:30:00' AND CONCAT(cell_time,":00") < '03:00:00'  THEN 6
WHEN  CONCAT(cell_time,":00") >= '03:00:00' AND CONCAT(cell_time,":00") < '03:30:00'  THEN 7
WHEN  CONCAT(cell_time,":00") >= '03:30:00' AND CONCAT(cell_time,":00") < '04:00:00'  THEN 8
WHEN  CONCAT(cell_time,":00") >= '04:00:00' AND CONCAT(cell_time,":00") < '04:30:00'  THEN 9
WHEN  CONCAT(cell_time,":00") >= '04:30:00' AND CONCAT(cell_time,":00") < '05:00:00'  THEN 10
WHEN  CONCAT(cell_time,":00") >= '05:00:00' AND CONCAT(cell_time,":00") < '05:30:00'  THEN 11
WHEN  CONCAT(cell_time,":00") >= '05:30:00' AND CONCAT(cell_time,":00") < '06:00:00'  THEN 12
WHEN  CONCAT(cell_time,":00") >= '06:00:00' AND CONCAT(cell_time,":00") < '06:30:00'  THEN 13
WHEN  CONCAT(cell_time,":00") >= '06:30:00' AND CONCAT(cell_time,":00") < '07:00:00'  THEN 14
WHEN  CONCAT(cell_time,":00") >= '07:00:00' AND CONCAT(cell_time,":00") < '07:30:00'  THEN 15
WHEN  CONCAT(cell_time,":00") >= '07:30:00' AND CONCAT(cell_time,":00") < '08:00:00'  THEN 16
WHEN  CONCAT(cell_time,":00") >= '08:00:00' AND CONCAT(cell_time,":00") < '08:30:00'  THEN 17
WHEN  CONCAT(cell_time,":00") >= '08:30:00' AND CONCAT(cell_time,":00") < '09:00:00'  THEN 18
WHEN  CONCAT(cell_time,":00") >= '09:00:00' AND CONCAT(cell_time,":00") < '09:30:00'  THEN 19
WHEN  CONCAT(cell_time,":00") >= '09:30:00' AND CONCAT(cell_time,":00") < '10:00:00'  THEN 20
WHEN  CONCAT(cell_time,":00") >= '10:00:00' AND CONCAT(cell_time,":00") < '10:30:00'  THEN 21
WHEN  CONCAT(cell_time,":00") >= '10:30:00' AND CONCAT(cell_time,":00") < '11:00:00'  THEN 22
WHEN  CONCAT(cell_time,":00") >= '11:00:00' AND CONCAT(cell_time,":00") < '11:30:00'  THEN 23
WHEN  CONCAT(cell_time,":00") >= '11:30:00' AND CONCAT(cell_time,":00") < '12:00:00'  THEN 24
WHEN  CONCAT(cell_time,":00") >= '12:00:00' AND CONCAT(cell_time,":00") < '12:30:00'  THEN 25
WHEN  CONCAT(cell_time,":00") >= '12:30:00' AND CONCAT(cell_time,":00") < '13:00:00'  THEN 26
WHEN  CONCAT(cell_time,":00") >= '13:00:00' AND CONCAT(cell_time,":00") < '13:30:00'  THEN 27
WHEN  CONCAT(cell_time,":00") >= '13:30:00' AND CONCAT(cell_time,":00") < '14:00:00'  THEN 28
WHEN  CONCAT(cell_time,":00") >= '14:00:00' AND CONCAT(cell_time,":00") < '14:30:00'  THEN 29
WHEN  CONCAT(cell_time,":00") >= '14:30:00' AND CONCAT(cell_time,":00") < '15:00:00'  THEN 30
WHEN  CONCAT(cell_time,":00") >= '15:00:00' AND CONCAT(cell_time,":00") < '15:30:00'  THEN 31
WHEN  CONCAT(cell_time,":00") >= '15:30:00' AND CONCAT(cell_time,":00") < '16:00:00'  THEN 32
WHEN  CONCAT(cell_time,":00") >= '16:00:00' AND CONCAT(cell_time,":00") < '16:30:00'  THEN 33
WHEN  CONCAT(cell_time,":00") >= '16:30:00' AND CONCAT(cell_time,":00") < '17:00:00'  THEN 34
WHEN  CONCAT(cell_time,":00") >= '17:00:00' AND CONCAT(cell_time,":00") < '17:30:00'  THEN 35
WHEN  CONCAT(cell_time,":00") >= '17:30:00' AND CONCAT(cell_time,":00") < '18:00:00'  THEN 36
WHEN  CONCAT(cell_time,":00") >= '18:00:00' AND CONCAT(cell_time,":00") < '18:30:00'  THEN 37
WHEN  CONCAT(cell_time,":00") >= '18:30:00' AND CONCAT(cell_time,":00") < '19:00:00'  THEN 38
WHEN  CONCAT(cell_time,":00") >= '19:00:00' AND CONCAT(cell_time,":00") < '19:30:00'  THEN 39
WHEN  CONCAT(cell_time,":00") >= '19:30:00' AND CONCAT(cell_time,":00") < '20:00:00'  THEN 40
WHEN  CONCAT(cell_time,":00") >= '20:00:00' AND CONCAT(cell_time,":00") < '20:30:00'  THEN 41
WHEN  CONCAT(cell_time,":00") >= '20:30:00' AND CONCAT(cell_time,":00") < '21:00:00'  THEN 42
WHEN  CONCAT(cell_time,":00") >= '21:00:00' AND CONCAT(cell_time,":00") < '21:30:00'  THEN 43
WHEN  CONCAT(cell_time,":00") >= '21:30:00' AND CONCAT(cell_time,":00") < '22:00:00'  THEN 44
WHEN  CONCAT(cell_time,":00") >= '22:00:00' AND CONCAT(cell_time,":00") < '22:30:00'  THEN 45
WHEN  CONCAT(cell_time,":00") >= '22:30:00' AND CONCAT(cell_time,":00") < '23:00:00'  THEN 46
WHEN  CONCAT(cell_time,":00") >= '23:00:00' AND CONCAT(cell_time,":00") < '23:30:00'  THEN 47
WHEN  CONCAT(cell_time,":00") >= '23:30:00' AND CONCAT(cell_time,":00") < '00:00:00'  THEN 48
ELSE  0 
END AS time_label
,real_wait_time
,yugu_wait_time
FROM 
tb2
LEFT JOIN
(
SELECT 
store_name
,store_code
FROM 
cmdm.dim_pub_store_basic_lite
WHERE ds = "20230422"
) a 
ON tb2.store_name = a.store_name
--关联日期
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
b.ds = REPLACE(tb2.date,'-','') 

