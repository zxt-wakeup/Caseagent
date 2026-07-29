--@exclude_input=alg_prd.ads_alg_anticheat_rule
--@exclude_input=udi.src_crm_black_record_df
--@exclude_input=udi.src_crm_black_record_df
--odps sql 
--********************************************************************--
--创建时间:2025-05-14 15:41:16
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH crm_black_record_old AS (
    SELECT 
        a.member_id
        ,code rule_code
        ,cast(type as STRING ) type
        ,case when type=7 then '冻结'
            when type=1 then '封禁'
            when type=8 then '弹窗'
            when type=9 then '滑块'
            else '其他' END type_name
        ,b.rule_desc rule_desc
        ,a.gmt_create
        ,a.gmt_create_dt
        ,a.expire_time
        ,a.expire_time_dt 
        ,extra_info
        ,case when type=7 and data_diff=1 then 4
            when type=7 and data_diff<=7 then 5
            when type=7 and data_diff<=30 then 6
            when type=7 and data_diff<=90 then 7
            when type=7 and data_diff<=180 then 8
            when type=7 and data_diff<=360 then 9
            when type=7 and data_diff>360 then 10
            when type=8 then 3 
            when type=1 then 10
            when rule_score is NULL then 1
         else rule_score end  score
        ,case when type in (7) then data_diff
            when type in (1) then 9999 
         else 0 end black_days
        ,prompt
        ,'' status
        ,if(code='crm_freeze','hdl_crm','hdl_data') source_type
        ,'{}' risk_info
        ,'{}' rule_feature
        ,'{}' handle_process
        ,'{}' extra_data
        ,'1' valid
        ,'1' is_rule_valid
    FROM 
    (
        select member_id,type,code,gmt_create,expire_time,prompt,priority,extra_info
            ,TO_CHAR(gmt_create, 'yyyymmdd') AS gmt_create_dt  
            ,TO_CHAR(expire_time, 'yyyymmdd') AS expire_time_dt
            ,DATEDIFF(expire_time,gmt_create) data_diff
        from udi.src_crm_black_record_df 
        WHERE ds = '${bizdate}' and LENGTH(member_id)>8
        GROUP BY member_id,type,code,gmt_create,expire_time,prompt,priority,extra_info
    )a 
    LEFT JOIN (
        select * from alg_prd.ads_alg_anticheat_rule_df where ds = '${bizdate}'
    ) b ON a.code = b.rule_id 
    
)
,crm_black_record_new as (
    SELECT 
        member_id
        ,code rule_code
        ,type
        ,case when type=7 then '冻结'
            when type=1 then '封禁'
            when type=8 then '弹窗'
            when type=9 then '滑块'
            else '其他' END type_name
        ,b.rule_desc
        ,CAST(start_time AS STRING ) gmt_create
        ,TO_CHAR(start_time, 'yyyymmdd') AS gmt_create_dt
        ,CAST(end_time AS STRING ) expire_time
        ,TO_CHAR(end_time, 'yyyymmdd') AS expire_time_dt
        ,score
        ,case when type in (7)
            then DATEDIFF(TO_DATE(TO_CHAR(end_time,'yyyymmdd'),'yyyymmdd'), TO_DATE(TO_CHAR(start_time,'yyyymmdd'),'yyyymmdd')) 
            when type in (1) then 9999 
            else 0 end black_days
        ,prompt
        ,status
        ,source_type
        ,risk_info
        ,rule_feature
        ,handle_process
        ,extra extra_data
        ,valid
        ,is_rule_valid
    FROM alg_prd.ods_alg_anticheat_member_offline_risk_record_df a
    LEFT JOIN (
        select * from alg_prd.ads_alg_anticheat_rule_df where ds = '${bizdate}'
    ) b ON a.code = b.rule_id 
    WHERE a.ds = '${bizdate}' and nvl(a.code,'')<>''
    order by start_time desc 
)


INSERT OVERWRITE TABLE alg_prd.dwd_alg_anticheat_crm_black_record_df PARTITION (ds = '${bizdate}')
SELECT 
    member_id,
    rule_code,
    type,
    type_name,
    rule_desc,
    gmt_create,
    gmt_create_dt,
    expire_time,
    expire_time_dt,
    score,
    black_days,
    prompt,
    status,
    source_type,
    risk_info,
    rule_feature,
    handle_process,
    extra_data,
    valid,
    is_rule_valid
FROM 
(
    SELECT 
        COALESCE(a.member_id, b.member_id) AS member_id,
        COALESCE(b.rule_code, a.rule_code) AS rule_code,
        COALESCE(a.type, b.type) AS type,
        COALESCE(a.type_name, b.type_name) AS type_name,
        COALESCE(a.rule_desc, b.rule_desc) AS rule_desc,
        COALESCE(a.gmt_create, b.gmt_create) AS gmt_create,
        COALESCE(a.gmt_create_dt, b.gmt_create_dt) AS gmt_create_dt,
        COALESCE(a.expire_time, b.expire_time) AS expire_time,
        COALESCE(a.expire_time_dt, b.expire_time_dt) AS expire_time_dt,
        COALESCE(a.score, b.score) AS score,
        COALESCE(a.black_days, b.black_days) AS black_days,
        COALESCE(a.prompt, b.prompt) AS prompt,
        COALESCE(a.status, b.status) AS status,
        COALESCE(a.source_type, b.source_type) AS source_type,
        COALESCE(a.risk_info, b.risk_info) AS risk_info,
        COALESCE(a.rule_feature, b.rule_feature) AS rule_feature,
        COALESCE(a.handle_process, b.handle_process) AS handle_process,
        COALESCE(a.extra_data, b.extra_data) AS extra_data,
        COALESCE(a.valid, b.valid) AS valid,
        COALESCE(a.is_rule_valid, b.is_rule_valid) AS is_rule_valid
    FROM crm_black_record_new a 
    FULL OUTER JOIN crm_black_record_old b 
    ON a.member_id = b.member_id 
    AND a.gmt_create_dt = b.gmt_create_dt AND a.rule_code = b.rule_code
)GROUP BY member_id,rule_code,type,type_name,rule_desc,gmt_create,gmt_create_dt,expire_time,expire_time_dt,score,black_days,prompt,status,source_type,risk_info,rule_feature,handle_process,extra_data,valid,is_rule_valid
;


-- select * from alg_prd_dev.dwd_alg_anticheat_crm_black_record_df where ds = '${bizdate}'

-- DROP TABLE dwd_alg_anticheat_crm_black_record_df
-- CREATE TABLE IF NOT EXISTS dwd_alg_anticheat_crm_black_record_df(
-- 	member_id STRING COMMENT '会员账号',
--     rule_code STRING COMMENT '策略号',
-- 	 `type` STRING COMMENT '处置类型',
-- 	 type_name STRING COMMENT '处置名称',
-- 	 rule_desc STRING COMMENT '策略说明',
-- 	 gmt_create STRING COMMENT '生效时间',
-- 	 gmt_create_dt STRING COMMENT '生效时间',
-- 	 expire_time STRING COMMENT '过期时间',
-- 	 expire_time_dt STRING COMMENT '过期时间',
--      score STRING COMMENT '风险分',
-- 	 black_days STRING COMMENT '处置天数',
-- 	 prompt STRING,
--      status STRING COMMENT '状态',
--      source_type STRING COMMENT '来源',
-- 	 risk_info STRING COMMENT '风险信息',
--      rule_feature STRING COMMENT '策略特征',
--      handle_process STRING COMMENT '处置流程',
--      extra_data STRING,
--      valid STRING COMMENT '是否生效',
-- 	 is_rule_valid STRING COMMENT '是否命中策略'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='黑产处置');
