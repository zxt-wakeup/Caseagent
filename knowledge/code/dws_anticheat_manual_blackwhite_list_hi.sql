--@exclude_output=alg_prd.dws_anticheat_blackwhite_list_hi
--odps sql 
--********************************************************************--
--创建时间:2023-04-12 12:15:06
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with data as (
select mbr_mobile,mbr_id,dt.replace('.',''),'20991231','mb000102' as rule_codes,
case when treatment like '%封禁%' then 'black'
when treatment = '灰名单' or treatment like '%提醒%' then 'gray'
when treatment = '黑名单' then 'black'
when treatment = '已注销' then 'black'
when treatment = '白名单' then 'white'
else '' end as type
from alg_prd.ads_anticheat_operator_feishusheet_di where ds>='20230101' and (treatment like '%封禁%' or treatment like '%名单%' or treatment='短信提醒' or treatment='暂不提醒' or treatment='已注销' )
)
INSERT OVERWRITE TABLE alg_prd.dws_anticheat_blackwhite_list_hi 
PARTITION (type,ds,hh)
SELECT *,'${today}' as ds,'hourly_manual' as hh FROM 
(
select * from data where type='white'
union all
select * from data where type='black' and mbr_mobile not in (select mbr_mobile from data where type='white')
union all
select * from data where type='gray' and mbr_mobile not in (select mbr_mobile from data where type in ('white','black'))
) a