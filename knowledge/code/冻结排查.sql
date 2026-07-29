--odps sql 
--********************************************************************--
--创建时间:2023-07-25 15:00:30
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select mbr_id,rule_status as history_rule_status
,rule_code as history_rule_code
,create_time as hr_create_time
,expire_time as hr_expire_time 
from alg_prd.dws_anticheat_rule_status_hf 
where ds=max_pt("alg_prd.dws_anticheat_rule_status_hf")
--and expire_time>"{now}" and create_time<"{now}"
AND mbr_id="n-65666930"


    select a.*
    ,CASE WHEN rule_type = "bn" THEN 1
    WHEN rule_type = "fr" THEN 2
    WHEN rule_type = "cp" THEN 3
    WHEN rule_type = "ht" THEN 4
    ELSE 5 END as priority
    from 
    (
select 
    GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.memberId') as mbr_id
    ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.mobile') as mbr_mobile
    ,rule_code
    ,execute_code
    ,SUBSTRING(rule_code,1,2) as rule_type
    ,GET_JSON_OBJECT(execute_msg,'$.createTime') as create_time
    ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') as expire_time
    ,GET_JSON_OBJECT(execute_msg,'$.ret.success') as is_success
     from alg_prd.dws_anticheat_rule_hi
     WHERE GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.memberId') = "n-65666930"
AND  ds >= '20230508' and type='mbr' and execute_code=1
    ) a