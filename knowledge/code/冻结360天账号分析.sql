--odps sql 
--********************************************************************--
--创建时间:2023-07-24 09:42:04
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
b.mbr_mobile 
,a.mbr_id
,b.mbr_level_name
,b.mbr_discnt_name
,IF(a.expireTime<=GETDATE(),"已过期","正在冻结") as fr_fr_status  
,IF(b.mbr_mobile IS null ,"已注销","未注销") as mobile_status  
,a.rule_text
,a.createTime
,a.expireTime
FROM 
(
SELECT 
mbr_id
,createTime
,expireTime
,rule_text
FROM 
(
SELECT 
key AS mbr_id
,rule_text
,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
,ROW_NUMBER() OVER(PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn 
FROM 
alg_prd.dws_anticheat_rule_hi 
WHERE 
type='mbr'
AND 
ds>='20230508'
AND rule_code  IN ('fr001401','fr001501','fr001601','fr001801','fr002001','fr100001')
AND execute_code = '1'
)
WHERE rn = 1
AND expireTime >="2024-01-01 00:00:00"
) a   
LEFT JOIN 
(
SELECT  
mbr_id
,mbr_level_name
,mbr_mobile
,mbr_discnt_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = '0'
) b      
ON a.mbr_id = b.mbr_id  