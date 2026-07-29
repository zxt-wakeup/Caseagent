--odps sql 
--********************************************************************--
--创建时间:2023-06-26 09:45:01
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;
--1.根据号码查会员特征 2.要总量会员特征

CREATE TABLE uat.pos_30 LIFECYCLE 3 AS 

--有历史的会员
WITH mbr AS (
--SELECT mbr_mobile
--        ,mbr_level_name
--        ,mbr_id
--FROM 
--(
SELECT  mbr_mobwile
        ,mbr_level_name
        ,mbr_id
        --,ROW_NUMBER() OVER(PARTITION BY mbr_mobile ORDER BY reg_time DESC) AS rn    
FROM    cmdm.dim_mbr_basic
WHERE   ds = '20230625'
--AND     mbr_status_code = '0'
AND     mbr_level_code IN ('1','2','3','4')
)

,block_log AS (
select a.*
,CASE WHEN rule_type = "bn" THEN 1
WHEN rule_type = "fr" THEN 2
WHEN rule_type = "cp" THEN 3
WHEN rule_type = "ht" THEN 4
ELSE 5 END as priority
FROM 
(
select 
rule_text
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.memberId') as mbr_id
,SUBSTRING(rule_code,1,2) as rule_type
,GET_JSON_OBJECT(execute_msg,'$.createTime') as create_time
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') as expire_time
from alg_prd.dws_anticheat_rule_hi 
where 
ds >= '20230508' 
AND 
ds <= '${bizdate}'
and type='mbr' 
and execute_code=1 
AND GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.memberId') IN (SELECT mbr_id FROM mbr)
) a 
)

,fr_cnt AS (
        select mbr_id,count(1) as fr_cnt
        from block_log
        WHERE rule_type = 'fr'
        group by mbr_id
)

,fr_status AS (
select 
mbr_id,
rule_text,
rule_type,
create_time,
expire_time,
IF(datediff(CAST(expire_time AS DATETIME) ,CAST(create_time AS DATETIME),'dd')=0,1,datediff(CAST(expire_time AS DATETIME) ,CAST(create_time AS DATETIME),'dd')) AS fr_day
from
(
select block_log.*,
ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY priority asc,create_time desc) rn --选取当天当前最新状态
from block_log
) a 
where rn = 1
AND rule_type = 'fr'
)

,pos AS (
SELECT  
mbr_id,COUNT(*) AS pos_ct ,COUNT(DISTINCT b.city_name) AS pos_city
FROM    (
            SELECT  
                    mbr_id
                    ,store_code
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds <= '${bizdate}'
            AND     ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
            AND     mbr_id IN (SELECT mbr_id FROM mbr )
        ) a
JOIN    (
            SELECT  
                    store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
)
,device  AS (
SELECT 
mbr_id
,device_id
FROM 
(
SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
        ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
        ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
        ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
FROM    udi.src_shence_events_di
WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (SELECT mbr_id FROM mbr )
AND     CONCAT(ys,ms,ds) <= '${bizdate}'
AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
)
GROUP BY mbr_id,device_id
)

,abnormal AS (
SELECT 
device_id,COUNT(DISTINCT mbr_id) AS device_mbr,IF(COUNT(DISTINCT mbr_id)>3,'异常','正常') AS if_abnormal
FROM 
(
SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
        ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
        ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
        ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
FROM    udi.src_shence_events_di
WHERE   CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) IN (SELECT device_id FROM device )
AND     CONCAT(ys,ms,ds) <= '${bizdate}'
AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
AND     GET_JSON_OBJECT(value,'$.login_id') IS NOT NULL
AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
)
GROUP BY device_id
)
--SELECT * FROM abnormal



SELECT 
mbr.mbr_mobile
,mbr.mbr_level_name
,mbr.mbr_id
,fr_cnt.fr_cnt
,fr_status.create_time
,IF(fr_status.create_time IS NULL ,'否','是') AS if_fr
,pos.pos_ct
,pos.pos_city
,device.device_id
,abnormal.device_mbr
,abnormal.if_abnormal
FROM 
mbr 
LEFT JOIN 
fr_cnt
ON mbr.mbr_id = fr_cnt.mbr_id
LEFT JOIN 
fr_status
ON mbr.mbr_id = fr_status.mbr_id
LEFT JOIN 
pos
ON  mbr.mbr_id = pos.mbr_id
LEFT JOIN 
device 
ON mbr.mbr_id = device.mbr_id
LEFT JOIN 
abnormal
ON device.device_id = abnormal.device_id
WHERE pos.pos_ct >= 3 OR pos.pos_city >= 3 