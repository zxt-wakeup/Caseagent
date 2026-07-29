--odps sql 
--********************************************************************--
--创建时间:2024-03-19 14:47:11
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 一天不同门店结账4次 近30天
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "ss000101"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2



-- 一天不同门店结账4次 近15天
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "ss000101"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-14,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-14,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2



-- 一天不同门店结账4次 近7天
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "ss000101"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-6,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-6,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2





SELECT
mbr_id
,COUNT(*) AS pos_cnt
,count(DISTINCT store_code) AS stores
FROM
edw_prd.dwd_trd_pos_bill_di
WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND  ${bizdate}
AND mbr_id <>'' AND mbr_id IS NOT NULL
GROUP BY mbr_id
HAVING 
mbr_id = 'n-52538955686176'


--消费详情最细粒度
SELECT
*
FROM
edw_prd.dwd_trd_pos_bill_di
WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND  ${bizdate}
AND mbr_id <>'' AND mbr_id IS NOT NULL
AND 
mbr_id = 'n-52538955686176'









--  ipad端，一天内不同门店登录5次
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "fr003001"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2



-- 看看命中 两个策略的人数
SELECT
*
FROM 
(
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "ss000101"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2
) a 
FULL OUTER JOIN 
(
SELECT 
member_id
,code
,count(*)
FROM 
(
SELECT  member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') AS ds
FROM    udi.src_crm_black_record_df 
WHERE   ds = ${bizdate} --最新分区
AND code = "fr003001"
AND TO_CHAR(gmt_create, 'yyyymmdd') = TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑2
AND TO_CHAR(gmt_create, 'yyyymmdd') BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
-- AND member_id = "n-99899024662816"
GROUP BY member_id
        ,code
        ,TO_CHAR(expire_time, 'yyyymmdd') --过滤掉坑1
)  
WHERE ds BETWEEN  TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-29,'dd'),'yyyymmdd') AND ${bizdate}
GROUP BY 
member_id
,code
HAVING COUNT(*) >= 2   
) b
ON a.member_id = b.member_id





--命中详情
SELECT  id
         ,type
         ,code
         ,mobile
         ,member_id
         ,next_register_time
         ,gmt_create
         ,extra_info
         ,expire_time
         ,prompt
         ,priority
 FROM    udi.src_crm_black_record_df
 WHERE   ds = ${bizdate} 
 AND member_id = "n-52538955686176"


--消费详情：
SELECT 
*
FROM 
(
SELECT
mbr_id
,bill_time
,store_code
,bill_money
,coupon_money
,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"), DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
FROM
edw_prd.dwd_trd_pos_bill_di
WHERE ds=${bizdate}
AND mbr_id <>'' AND mbr_id IS NOT NULL
AND  mbr_id = 'n-52538955686176'
) a  
JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=${bizdate}
) b on a.store_code = b.store_code


--冻结详情
SELECT member_id
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND expire_time >= GETDATE()
GROUP BY member_id;