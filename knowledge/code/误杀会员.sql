--odps sql 
--********************************************************************--
--创建时间:2023-12-12 18:18:38
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--解封会员

SELECT
key
FROM       
alg_prd.dws_anticheat_rule_hi
WHERE 
type='mbr'
AND 
ds >= '20231208'
AND 
hh<='24'
AND 
rule_code IN ('fr002001','fr001901')
AND 
execute_code = '1'
GROUP BY 
key
HAVING key IN (
SELECT  login_id AS mbr_id
FROM    udi.ods_emr_events_di 
WHERE   
ds >= "20231208"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform = '门店点餐系统'
GROUP BY login_id
)



--误伤会员2

WITH a AS (

SELECT
ds,
key
FROM       
alg_prd.dws_anticheat_rule_hi
WHERE 
type='mbr'
AND 
ds >= '20231208'
AND 
hh<='24'
AND 
rule_code IN ('fr002001','fr001901')
AND 
execute_code = '1'
GROUP BY 
ds,key

), b AS (

SELECT  login_id AS mbr_id , ds
FROM    udi.ods_emr_events_di 
WHERE   
ds >= "20231208"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform = '门店点餐系统'
GROUP BY login_id , ds

)
, c AS (

SELECT
key 
,ds
FROM       
alg_prd.dws_anticheat_rule_hi
WHERE 
type = 'mbr'
AND 
ds >= '20231208'
AND 
hh<='24'
AND 
substr(rule_code,1,2) NOT IN ('mn')
AND 
rule_code NOT IN ('fr002001','fr001901'，'ht000301')
AND 
execute_code = '1'
GROUP BY 
key
,ds

)

SELECT * FROM
 a 
 LEFT JOIN b 
 on a.ds = b.ds AND a.key = b.mbr_id 
 LEFT JOIN c 
 ON a.ds = c.ds AND a.key = c.key




--误伤会员3

SELECT key FROM 
(
SELECT
key
FROM       
alg_prd.dws_anticheat_rule_hi
WHERE 
type='mbr'
AND 
ds >= '20231208'
AND 
hh<='24'
AND 
rule_code IN ('fr002001','fr001901')
AND 
execute_code = '1'
GROUP BY 
key
HAVING key IN (
SELECT  login_id AS mbr_id
FROM    udi.ods_emr_events_di 
WHERE   
ds >= "20231208"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform = '门店点餐系统'
GROUP BY login_id
)
)
WHERE 
key NOT IN 
(
SELECT
mbr_id
FROM alg_prd.dws_anticheat_blackwhite_list_hi
WHERE type = 'black' 
AND ds >= '20230508' AND ds < '20231208'
GROUP BY mbr_id
HAVING mbr_id IS NOT NULL 
)
