--odps sql 
--********************************************************************--
--创建时间:2023-07-14 10:58:36
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--CREATE TABLE uat.day LIFECYCLE 1 AS 

WITH data AS (
SELECT 
a.mbr_id
,mobile_no
,c.mbr_level_name
,store_id
,city_name
,day
,hh
,mi
,int(mi/10) AS tag_10
,int(mi/30) AS tag_30
,CASE WHEN hh > 0 AND hh < 10 THEN "00—10"
      WHEN hh >= 10 AND hh < 16 THEN "10—16"
      WHEN hh >= 16 AND hh < 21 THEN "16—20"
      ELSE '21-00'
      END AS tag
FROM 
(
SELECT  customer_key AS mbr_id
        ,mobile_no
        ,store_id
        ,cast(SUBSTRING(login_time,1,19) AS DATETIME )
        ,TO_CHAR(cast(SUBSTRING(login_time,1,19) AS DATETIME ),'yyyymmdd') AS day  
        ,HOUR(cast(SUBSTRING(login_time,1,19) AS DATETIME )) AS hh
        ,MINUTE(cast(SUBSTRING(login_time,1,19) AS DATETIME)) AS mi
FROM    udi.src_cust_info_collection_di a --顾客到店记录表
WHERE   ds < '${bizdate}'
AND     ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd')
) a     
JOIN    (
            SELECT  store_no
                    ,store_code
                    ,store_name
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
        ) b
ON      a.store_id = b.store_no
LEFT JOIN (
SELECT 
    mbr_id,mbr_level_name
FROM
    cmdm.dim_mbr_basic 
WHERE ds=MAX_PT("cmdm.dim_mbr_basic")  
) c     
ON a.mbr_id = c.mbr_id
)
----1.0小时级别间隔
--SELECT 
--mbr_id
--,mobile_no
--,mbr_level_name
--,day
--,tag
--,COUNT(distinct store_id) AS login_store
--,COUNT(distinct city_name) AS login_city
--FROM 
--data 
--GROUP BY 
--mbr_id
--,mobile_no
--,day
--,tag
--,mbr_level_name
--HAVING COUNT(distinct store_id)>2
--ORDER BY day,tag

--2.0天级别
SELECT 
mbr_id
,mobile_no
,mbr_level_name
,day
,COUNT(distinct store_id) AS login_store
,COUNT(distinct city_name) AS login_city
FROM 
data 
GROUP BY 
mbr_id
,mobile_no
,day
,mbr_level_name
HAVING COUNT(distinct store_id)>2
ORDER BY day

--3.0每隔10分钟
--SELECT 
--mbr_id
--,mobile_no
--,mbr_level_name
--,day
--,hh
--,tag_10
--,COUNT(distinct store_id) AS login_store
--,COUNT(distinct city_name) AS login_city
--FROM 
--data 
--GROUP BY 
--mbr_id
--,mobile_no
--,day
--,tag_10
--,hh
--,mbr_level_name
--HAVING COUNT(distinct store_id)>2
--ORDER BY day,tag_10,hh

----4.0每隔30分钟
--SELECT 
--mbr_id
--,mobile_no
--,mbr_level_name
--,day
--,hh
--,tag_30
--,COUNT(distinct store_id) AS login_store
--,COUNT(distinct city_name) AS login_city
--FROM 
--data 
--GROUP BY 
--mbr_id
--,mobile_no
--,day
--,tag_30
--,hh
--,mbr_level_name
--HAVING COUNT(distinct store_id)>2
--ORDER BY day,tag_30,hh