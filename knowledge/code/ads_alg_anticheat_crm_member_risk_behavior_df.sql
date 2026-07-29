--@exclude_input=alg_prd.src_crm_member_risk_behavior_record_di
--@exclude_input=alg_prd.src_crm_member_risk_behavior_record_df
--odps sql 
--********************************************************************--
--创建时间:2025-09-26 14:45:42
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_crm_member_risk_behavior_df PARTITION(ds='${bizdate}')
SELECT 
    member_id,
    req_json,
    resp_json,
    type,
    channel,
    cast(gmt_create as DATETIME) gmt_create,
    event_name,
    handle_strategy_id,
    handle_suggest,
    GET_JSON_OBJECT(req_json,'$.phone') phone,
    GET_JSON_OBJECT(handle_suggest,'$.riskResultCode') risk_result_code,
    GET_JSON_OBJECT(handle_suggest,'$.riskPrompt') risk_prompt,
    GET_JSON_OBJECT(GET_JSON_OBJECT(resp_json,'$.detail'),'$.model') model,
    GET_JSON_OBJECT(GET_JSON_OBJECT(resp_json,'$.detail'),'$.hits') hits
FROM 
alg_prd.src_crm_member_risk_behavior_record_di
WHERE ds >= '20260331' 
    and ((event_name in ('register') and GET_JSON_OBJECT(handle_suggest,'$.riskResultCode')!='PASS') 
        OR (event_name in ('posRegister')))

-- SELECT *
-- FROM alg_prd.ads_alg_anticheat_crm_member_risk_behavior_df
-- WHERE ds = '${bizdate}'

-- DROP TABLE ads_alg_anticheat_crm_member_risk_behavior_df;
-- CREATE TABLE IF NOT EXISTS ads_alg_anticheat_crm_member_risk_behavior_df(
-- 	 member_id STRING COMMENT '会员Id',
-- 	 req_json STRING COMMENT '请求参数',
-- 	 resp_json STRING COMMENT '返回结果',
-- 	 `type` BIGINT COMMENT '类型 1-实时，2-离线',
-- 	 channel STRING COMMENT '风控渠道 参考枚举',
-- 	 gmt_create DATETIME COMMENT '创建时间',
-- 	 event_name STRING COMMENT '事件名称',
-- 	 handle_strategy_id BIGINT COMMENT '处理策略ID',
-- 	 handle_suggest STRING COMMENT '处理结果建议',
--     phone STRING COMMENT '手机号',
--     risk_result_code STRING COMMENT '风险结果码',
--     risk_prompt STRING COMMENT '风险提示',
--     model STRING COMMENT '策略id',
--     hits STRING COMMENT '命中'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='会员风险记录表') 
-- LIFECYCLE 36500;
