--@exclude_output=alg_prd.dws_anticheat_rule_status_hf
--@exclude_input=alg_prd.dws_anticheat_rule_hi
--odps sql 
--********************************************************************--
--创建时间:2023-04-26 13:49:14
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with block_log as (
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
where ds >= '20230508' and type='mbr' and execute_code=1
    ) a
),
rule_stat AS (
    select mbr_id,TO_JSON(str_to_map(concat_ws(",",collect_set(concat(rule_code,":",rule_cnt))),",",":") ) as rule_stat
    from
    (
        select mbr_id,rule_code,count(1) as rule_cnt
        from block_log
        group by mbr_id,rule_code
    ) a group by mbr_id
),
mbr_status AS (
select mbr_id,
mbr_mobile,
rule_type,
rule_code,
create_time,
expire_time
from
(
select block_log.*,
ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY priority asc,create_time desc) rn
from block_log
) a where rn = 1
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_rule_status_hf 
PARTITION (ds='${today}')
select mbr_status.*,rule_stat.rule_stat,to_char(getdate(),"yyyy-mm-dd hh:mi:ss") as update_time from mbr_status join rule_stat on mbr_status.mbr_id = rule_stat.mbr_id