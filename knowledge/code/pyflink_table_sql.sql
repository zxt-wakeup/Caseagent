--odps sql 
--********************************************************************--
--创建时间:2023-10-12 17:53:12
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
        mbr_id
        ,COUNT(1) AS login_cnt
        ,COUNT(distinct b.store_code)  AS login_store_cnt
        ,COUNT(distinct b.city_name)  AS login_city_cnt
        ,COUNT(distinct concat(b.store_code,"-",a.table_id))  AS login_table_cnt
        ,COUNT(distinct IF(a.login_terminal = '1' ,b.city_name, NULL )) AS login_city_cnt_notpad
        ,MAX(login_time) AS last_login_time
    FROM
    (
        SELECT customer_key AS mbr_id,store_id,table_id,login_time,login_terminal
        FROM udi.src_cust_info_collection_hi 
        WHERE ds="20231007" and login_time<="2023-10-07 23:59:59.000"
    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT("cmdm.dim_pub_store_basic")
    ) b on a.store_id = b.store_no
GROUP BY mbr_id


--1
SELECT 
mbr_id
,login_time
,COUNT(DISTINCT store_table) AS login_cnt
FROM 
(
SELECT 
customer_key AS mbr_id
,CONCAT(store_id,table_id) AS store_table
,REPLACE (SUBSTRING(login_time,1,10),"-","") AS login_time
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231019" and login_time<="2023-10-19 23:59:59.000"
AND 
login_terminal = "1"
)
GROUP BY mbr_id,login_time 
HAVING login_time="20231019"
AND login_cnt > 6

--2
SELECT 
customer_key AS mbr_id
,CONCAT(store_id,table_id) AS store_table
,COUNT(*)
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231019" and login_time<="2023-10-19 23:59:59.000"
AND 
login_terminal = 1
GROUP BY customer_key,CONCAT(store_id,table_id)
HAVING COUNT(*)>1


--3
SELECT 
customer_key AS mbr_id
,COUNT(DISTINCT store_id)
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231019" and login_time<="2023-10-19 23:59:59.000"
AND 
login_terminal = "2"
GROUP BY customer_key
HAVING COUNT(DISTINCT store_id)>2



--开窗
SELECT
mbr_id
,MIN(dts_login_time) as login_time
,COUNT(DISTINCT dts_store_id) as store_cnt
FROM 
v_cust_info_collection
WHERE
dts_login_terminal = 2
GROUP BY 
HOP(dts_login_time,INTERVAL '1' HOUR,INTERVAL '5' SECOND)


,UNIX_TIMESTAMP(dts_login_time,'yyyy-MM-dd HH:mm:ss') as a
,FROM_UNIXTIME(UNIX_TIMESTAMP(dts_login_time,'yyyy-MM-dd HH:mm:ss')) as b
,TO_TIMESTAMP(FROM_UNIXTIME(UNIX_TIMESTAMP(dts_login_time,'yyyy-MM-dd HH:mm:ss'))) as c





--一个会员一天内登录多次桌台
SELECT 
customer_key AS mbr_id
,COUNT(DISTINCT store_id)
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231023" and login_time<="2023-10-23 23:59:59.000"
GROUP BY customer_key
HAVING COUNT(DISTINCT store_id)>2


SELECT 
customer_key AS mbr_id
,login_terminal
,COUNT(DISTINCT store_id)
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231107" and login_time <= "2023-11-07 23:59:59.000" AND login_time >= "2023-11-07 00:00:00.000"
GROUP BY customer_key,login_terminal
HAVING COUNT(DISTINCT store_id)>2



SELECT 
customer_key AS mbr_id
,store_id
,table_id
,login_terminal
,login_time
FROM udi.src_cust_info_collection_hi 
WHERE 
ds="20231107" 
and login_time <= "2023-11-07 23:59:59.000" AND login_time >= "2023-11-07 00:00:00.000"
AND customer_key = "n-91573202878272"