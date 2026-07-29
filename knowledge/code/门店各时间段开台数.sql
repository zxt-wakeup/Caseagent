--odps sql 
--********************************************************************--
--创建时间:2024-01-18 11:40:58
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH TABLE1 AS 
(SELECT  
    store_name,ds
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 0 AND INT(TO_CHAR(open_time,'hhmi')) < 30,1,0))       AS a1
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 30 AND INT(TO_CHAR(open_time,'hhmi')) < 100,1,0))     AS a2
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 100 AND INT(TO_CHAR(open_time,'hhmi')) < 130,1,0))    AS a3
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 130 AND INT(TO_CHAR(open_time,'hhmi')) < 200,1,0))    AS a4
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 200 AND INT(TO_CHAR(open_time,'hhmi')) < 230,1,0))    AS a5
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 230 AND INT(TO_CHAR(open_time,'hhmi')) < 300,1,0))    AS a6
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 300 AND INT(TO_CHAR(open_time,'hhmi')) < 330,1,0))    AS a7
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 330 AND INT(TO_CHAR(open_time,'hhmi')) < 400,1,0))    AS a8
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 400 AND INT(TO_CHAR(open_time,'hhmi')) < 430,1,0))    AS a9
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 430 AND INT(TO_CHAR(open_time,'hhmi')) < 500,1,0))    AS a10
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 500 AND INT(TO_CHAR(open_time,'hhmi')) < 530,1,0))    AS a11
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 530 AND INT(TO_CHAR(open_time,'hhmi')) < 600,1,0))    AS a12
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 600 AND INT(TO_CHAR(open_time,'hhmi')) < 630,1,0))    AS a13
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 630 AND INT(TO_CHAR(open_time,'hhmi')) < 700,1,0))    AS a14
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 700 AND INT(TO_CHAR(open_time,'hhmi')) < 730,1,0))    AS a15
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 730 AND INT(TO_CHAR(open_time,'hhmi')) < 800,1,0))    AS a16
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 800 AND INT(TO_CHAR(open_time,'hhmi')) < 830,1,0))    AS a17
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 830 AND INT(TO_CHAR(open_time,'hhmi')) < 900,1,0))    AS a18
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 900 AND INT(TO_CHAR(open_time,'hhmi')) < 930,1,0))    AS a19
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 930 AND INT(TO_CHAR(open_time,'hhmi')) < 1000,1,0))   AS a20
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1000 AND INT(TO_CHAR(open_time,'hhmi')) < 1030,1,0))  AS a21
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1030 AND INT(TO_CHAR(open_time,'hhmi')) < 1100,1,0))  AS a22
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1100 AND INT(TO_CHAR(open_time,'hhmi')) < 1130,1,0))  AS a23
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1130 AND INT(TO_CHAR(open_time,'hhmi')) < 1200,1,0))  AS a24
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1200 AND INT(TO_CHAR(open_time,'hhmi')) < 1230,1,0))  AS a25
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1230 AND INT(TO_CHAR(open_time,'hhmi')) < 1300,1,0))  AS a26
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1300 AND INT(TO_CHAR(open_time,'hhmi')) < 1330,1,0))  AS a27
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1330 AND INT(TO_CHAR(open_time,'hhmi')) < 1400,1,0))  AS a28
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1400 AND INT(TO_CHAR(open_time,'hhmi')) < 1430,1,0))  AS a29
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1430 AND INT(TO_CHAR(open_time,'hhmi')) < 1500,1,0))  AS a30
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1500 AND INT(TO_CHAR(open_time,'hhmi')) < 1530,1,0))  AS a31
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1530 AND INT(TO_CHAR(open_time,'hhmi')) < 1600,1,0))  AS a32
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1600 AND INT(TO_CHAR(open_time,'hhmi')) < 1630,1,0))  AS a33
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1630 AND INT(TO_CHAR(open_time,'hhmi')) < 1700,1,0))  AS a34
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1700 AND INT(TO_CHAR(open_time,'hhmi')) < 1730,1,0))  AS a35
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1730 AND INT(TO_CHAR(open_time,'hhmi')) < 1800,1,0))  AS a36
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1800 AND INT(TO_CHAR(open_time,'hhmi')) < 1830,1,0))  AS a37
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1830 AND INT(TO_CHAR(open_time,'hhmi')) < 1900,1,0))  AS a38
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1900 AND INT(TO_CHAR(open_time,'hhmi')) < 1930,1,0))  AS a39
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 1930 AND INT(TO_CHAR(open_time,'hhmi')) < 2000,1,0))  AS a40
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2000 AND INT(TO_CHAR(open_time,'hhmi')) < 2030,1,0))  AS a41
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2030 AND INT(TO_CHAR(open_time,'hhmi')) < 2100,1,0))  AS a42
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2100 AND INT(TO_CHAR(open_time,'hhmi')) < 2130,1,0))  AS a43
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2130 AND INT(TO_CHAR(open_time,'hhmi')) < 2200,1,0))  AS a44
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2200 AND INT(TO_CHAR(open_time,'hhmi')) < 2230,1,0))  AS a45
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2230 AND INT(TO_CHAR(open_time,'hhmi')) < 2300,1,0))  AS a46
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2300 AND INT(TO_CHAR(open_time,'hhmi')) < 2330,1,0))  AS a47
    ,SUM(IF(INT(TO_CHAR(open_time,'hhmi')) >= 2330,1,0)) AS  a48
    ,COUNT(1) AS 总计
FROM 
    edw_prd.dwd_trd_pos_bill_di
WHERE
    ds >= '20240108' AND ds <= '20240114'
AND store_type = '大陆'
GROUP BY 
    store_name
    ,ds)
SELECT 
    store_name
    ,AVG(a1)
,AVG(a2)
,AVG(a3)
,AVG(a4)
,AVG(a5)
,AVG(a6)
,AVG(a7)
,AVG(a8)
,AVG(a9)
,AVG(a10)
,AVG(a11)
,AVG(a12)
,AVG(a13)
,AVG(a14)
,AVG(a15)
,AVG(a16)
,AVG(a17)
,AVG(a18)
,AVG(a19)
,AVG(a20)
,AVG(a21)
,AVG(a22)
,AVG(a23)
,AVG(a24)
,AVG(a25)
,AVG(a26)
,AVG(a27)
,AVG(a28)
,AVG(a29)
,AVG(a30)
,AVG(a31)
,AVG(a32)
,AVG(a33)
,AVG(a34)
,AVG(a35)
,AVG(a36)
,AVG(a37)
,AVG(a38)
,AVG(a39)
,AVG(a40)
,AVG(a41)
,AVG(a42)
,AVG(a43)
,AVG(a44)
,AVG(a45)
,AVG(a46)
,AVG(a47)
,AVG(总计)
FROM 
    table1
GROUP BY 
store_name
;