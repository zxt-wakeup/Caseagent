--odps sql 
--********************************************************************--
--创建时间:2025-08-22 14:40:02
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    -- member_id,
    -- cipher_mobile,
    -- valid,
    -- start_time,
    -- end_time,
    -- risk_handle_strategy_code,
    score,
    -- handle_strategy_id,
    -- prompt,
    -- status,
    -- type,
    source_type,
    -- risk_info,
    -- handle_flag,
    -- gmt_create,
    -- gmt_modified,
    risk_info,
    GET_JSON_OBJECT(risk_info,'$.code') code,
    GET_JSON_OBJECT(risk_info,'$.riskInfo') riskInfo,
    GET_JSON_OBJECT(GET_JSON_OBJECT(risk_info,'$.riskInfo'),'$.rule_feature') rule_feature,
    GET_JSON_OBJECT(GET_JSON_OBJECT(risk_info,'$.riskInfo'),'$.reason') reason,
    GET_JSON_OBJECT(GET_JSON_OBJECT(risk_info,'$.riskInfo'),'$.dic_ret') dic_ret,
    GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(risk_info,'$.riskInfo'),'$.dic_ret'),'$.handle_fr_punishment') handle_fr_punishment,
    GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(risk_info,'$.riskInfo'),'$.dic_ret'),'$.handle_2plus') handle_2plus
FROM 
    alg_prd.src_crm_member_offline_risk_record_df
WHERE ds = '${bizdate}' and risk_info is not null;


SELECT *
FROM 
alg_prd.src_crm_member_offline_risk_record_df
WHERE ds = '${bizdate}' and member_id='n-104656466947488'


SELECT type,COUNT(1)
FROM udi.src_crm_black_record_df a
WHERE ds = '${bizdate}' 
    and TO_CHAR(expire_time,'yyyymmdd')>='20250822'
GROUP BY type

DROP TABLE ods_crm_member_offline_risk_record_df;
CREATE TABLE IF NOT EXISTS ods_alg_anticheat_member_offline_risk_record_df(
	 member_id STRING COMMENT '会员ID',
	 cipher_mobile STRING COMMENT '加密手机号',
	 valid STRING COMMENT '有效状态 ：1-有效，0-无效',
	 start_time DATETIME COMMENT '处置开始事件',
	 end_time DATETIME COMMENT '处置结束时间',
	 risk_handle_strategy_code STRING COMMENT '离线处置策略结果编码',
	 score STRING COMMENT '分数',
	 handle_strategy_id STRING COMMENT '处置策略id',
	 prompt STRING COMMENT '处置结果文案',
	 `status` STRING COMMENT '处理 结果状态',
	 `type` STRING,
	 source_type STRING COMMENT '来源 hdl_data -海底捞数据中心,shumei - 数美,hdl_crm- 海底捞CRM后台',
	 risk_info STRING COMMENT '离线风险信息',
	 handle_flag STRING COMMENT '处置标识。0-未处置过，1-处置过',
	 gmt_create DATETIME COMMENT '创建时间',
	 gmt_modified DATETIME COMMENT '修改时间',
     code STRING COMMENT '策略码',
     rule_feature STRING COMMENT '策略特征',
     is_rule_valid STRING COMMENT '策略是否有效',
     handle_process STRING COMMENT '处置过程',
     extra STRING COMMENT '扩展'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='会员离线风险记录表') 
LIFECYCLE 36500;


SELECT * from alg_prd.ods_alg_anticheat_member_offline_risk_record_df
WHERE ds = '${bizdate}' ORDER BY gmt_create DESC


SELECT *
FROM 
alg_prd.src_crm_member_offline_risk_record_df
WHERE ds = '${bizdate}'  ORDER BY gmt_create DESC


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
    case when rule_code='crm_freeze' THEN '人工'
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
    score 风险分
from 
alg_prd.ads_alg_anticheat_crm_black_record_df
WHERE ds=max_pt('alg_prd.ads_alg_anticheat_crm_black_record_df')
    and gmt_create_dt>20240101