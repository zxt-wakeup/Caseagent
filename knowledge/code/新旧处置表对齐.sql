--odps sql 
--********************************************************************--
--创建时间:2025-11-19 14:17:09
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select member_id,type,code,gmt_create,expire_time,prompt,priority,extra_info
    ,TO_CHAR(gmt_create, 'yyyymmdd') AS gmt_create_dt  
    ,TO_CHAR(expire_time, 'yyyymmdd') AS expire_time_dt
from udi.src_crm_black_record_df 
WHERE ds = '${bizdate}' and member_id in ('n-20691185','n-92348924731776')

select *
from alg_prd.ods_alg_anticheat_member_offline_risk_record_df 
where ds = '${bizdate}'
 and source_type='shumei' and nvl(code,'')='' 

select * from alg_prd.src_crm_member_offline_risk_record_df where ds = '${bizdate}'
and member_id= 'n-123590383698592'


select * from alg_prd.ads_alg_anticheat_crm_black_record_df where ds = '${bizdate}'
and member_id= 'n-154922086784288'

select *
from 
alg_prd.ads_alg_anticheat_crm_black_record_df
WHERE ds=max_pt('alg_prd.ads_alg_anticheat_crm_black_record_df')
    and member_id='n-153077019590176'


select * from alg_prd.src_crm_member_risk_behavior_record_df  
where ds='${bizdate}' and event_name = 'register' and req_json like '%19282704975%'

select *
from 
alg_prd.ads_alg_anticheat_mbr_ban_df
WHERE ds=max_pt('alg_prd.ads_alg_anticheat_mbr_ban_df')
    and member_id='n-153077019590176'


WITH base as (
    select 
    member_id 会员ID,
    mbr_mobile 手机号,
    mbr_level_name 会员等级,
    mbr_discnt_name 折扣信息,
    if(is_stu=1,'是','否')  是否大学生,
    belong_store_name 归属门店,
    mbr_status_current 会员当前状态,
    gmt_create_dt 处置时间,
    black_days 处置天数,
    rule_code 处置策略码,
    case when rule_code='crm_freeze' and ban_opt_name is not null THEN ban_opt_name 
        when rule_code='crm_freeze' and ban_opt_name is null THEN '人工'
        else '系统' end 处置操作来源,
    rule_desc 处置原因,
    expire_time_dt 过期时间,
    logoff_gmt_create 注销时间,
    logoff_operater_id 注销操作来源,
    logoff_comments 注销原因,
    mobile_current_mbr_id_list 手机号当前会员ID,
    case when type_name='封禁' and rule_code='crm_freeze'  THEN '人工永久封禁（CRM）'
        when type_name='冻结' and rule_code='crm_freeze'  THEN '人工冻结（CRM）'
        when type_name='冻结' THEN '策略冻结（fr策略）'
        when type_name='封禁' THEN '策略永久封禁（mb策略）'
        when type_name='弹窗' THEN '策略弹窗（ht策略）'
        when type_name='滑块' THEN '策略弹滑块（cp策略）'
        else '其他无动作策略（审核/入库等）' end 策略类型,
    rule_feature 策略特征,
    prompt 处置结果备注,
    handle_process,
    nvl(GET_JSON_OBJECT(handle_process,'$.handle_fr_punishment'),'0') 加重处罚,
    nvl(GET_JSON_OBJECT(handle_process,'$.handle_2plus'),'0') 2加会员降级,
    extra_data 其他,
    valid 是否生效,
    is_rule_valid 策略是否处置,
    source_type 来源,
    score 风险分,
    cur_score 当前剩余捞币,
    if(expire_time_dt='20991231','是','否') AS 是否永久封禁,
    month 月份,
    ban_opt_name 操作人
from 
alg_prd.ads_alg_anticheat_crm_black_record_df
WHERE ds=max_pt('alg_prd.ads_alg_anticheat_crm_black_record_df')
    and gmt_create_dt>20240101
)

SELECT *
from base 
where 处置操作来源='人工'




SELECT category_name,COUNT(1) 
from alg_prd_dev.ads_alg_ieos_marketing_calendar_item_di
WHERE ds=max_pt('alg_prd_dev.ads_alg_ieos_marketing_calendar_item_di')
GROUP BY category_name