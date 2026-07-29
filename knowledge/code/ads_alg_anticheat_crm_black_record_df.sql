--odps sql 
--********************************************************************--
--创建时间:2025-05-16 10:59:25
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH crm_black_record AS (
    select member_id,rule_code,type,type_name,rule_desc,gmt_create,gmt_create_dt,expire_time,expire_time_dt,
            score,black_days,prompt,status,source_type,risk_info,rule_feature,handle_process,extra_data,valid,is_rule_valid
        from alg_prd.dwd_alg_anticheat_crm_black_record_df
        WHERE ds = '${bizdate}'
        GROUP BY member_id,rule_code,type,type_name,rule_desc,gmt_create,gmt_create_dt,expire_time,expire_time_dt,
            score,black_days,prompt,status,source_type,risk_info,rule_feature,handle_process,extra_data,valid,is_rule_valid
        ORDER BY gmt_create DESC 
),
base as (
    SELECT 
        *,
        case when is_black=1 THEN black_type_name
                when logoff_gmt_create is not null then '注销'
                else mbr_status_name end mbr_status_current
    FROM crm_black_record a
    LEFT JOIN (
            SELECT 
            mbr_id,
            mbr_mobile,
            mbr_level_name,
            mbr_discnt_name,
            mbr_status_name,
            GET_JSON_OBJECT(pos_feature, '$.is_stu') AS is_stu,
            GET_JSON_OBJECT(mbr_feature, '$.belong_store_name') AS belong_store_name,
            GET_JSON_OBJECT(other_feature, '$.logoff_comments') AS logoff_comments,
            GET_JSON_OBJECT(other_feature, '$.logoff_gmt_create') AS logoff_gmt_create,
            GET_JSON_OBJECT(other_feature, '$.logoff_operater_id') AS logoff_operater_id,
            GET_JSON_OBJECT(black_feature, '$.is_black') AS is_black,
            GET_JSON_OBJECT(black_feature, '$.black_type_name') AS black_type_name,
            GET_JSON_OBJECT(mbr_feature,'$.mobile_current_mbr_id_list') mobile_current_mbr_id_list
        FROM 
        alg_prd.ads_alg_user_profile
        WHERE ds = '${bizdate}'
    ) b 
    ON a.member_id = b.mbr_id
)
,score AS -- mbr_id 唯一键
(
    SELECT  mbr_id                 -- 会员ID
            ,score_date            -- 日期（年月日）
            ,cur_score             -- 当前剩余捞币
            ,freeze_score          -- 当前冻结捞币
            ,cur_growth            -- 当前生效成长值
            ,overdue_score_next1m  -- 即将过期捞币-下月
            ,overdue_score_next2m  -- 即将过期捞币-下下月
            ,effect_growth_next1m  -- 即将生效成长值-下月
            ,overdue_growth_next1m -- 即将过期成长值-下月
    from 
    edw_prd.dws_mbr_score_growth_df
    where ds='${bizdate}'
)
,ban as (
    select member_id,TO_CHAR(gmt_create, 'yyyymmdd') gmt_create_dt,max(opt_name) opt_name
    from alg_prd.ads_alg_anticheat_mbr_ban_df
    where ds = '${bizdate}' and opt_name is not null
    GROUP BY member_id,TO_CHAR(gmt_create, 'yyyymmdd')
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_crm_black_record_df PARTITION (ds = '${bizdate}')
SELECT 
    a.member_id
    ,mbr_mobile
    ,mbr_level_name
    ,mbr_discnt_name
    ,mbr_status_current
    ,belong_store_name
    ,is_stu
    ,is_black
    ,logoff_comments
    ,logoff_gmt_create
    ,logoff_operater_id
    ,mobile_current_mbr_id_list
    ,rule_code
    ,type
    ,type_name
    ,rule_desc
    ,gmt_create
    ,a.gmt_create_dt
    ,expire_time
    ,expire_time_dt
    ,score
    ,black_days
    ,prompt
    ,status
    ,source_type
    ,risk_info
    ,rule_feature
    ,handle_process
    ,extra_data
    ,valid
    ,is_rule_valid
    ,cur_score
    ,SUBSTR(a.gmt_create_dt,1,6) month
    ,c.opt_name ban_opt_name
FROM base a 
LEFT JOIN score b
    ON a.member_id = b.mbr_id
LEFT JOIN ban c 
    ON a.member_id=c.member_id and a.gmt_create_dt=c.gmt_create_dt and a.rule_code='crm_freeze'
-- ;

-- DROP TABLE alg_prd.ads_alg_anticheat_crm_black_record_df;
-- CREATE TABLE alg_prd_dev.ads_alg_anticheat_crm_black_record_df (
--     member_id STRING COMMENT '会员账号',
--     mbr_mobile STRING COMMENT '会员手机号',
--     mbr_level_name STRING COMMENT '会员等级',
--     mbr_discnt_name STRING COMMENT '折扣信息',
--     mbr_status_current STRING COMMENT '会员当前状态',
--     belong_store_name STRING COMMENT '归属门店',
--     is_stu STRING COMMENT '是否大学生',
--     is_black STRING COMMENT '当前是否处于封禁冻结',
--     logoff_comments STRING COMMENT '注销原因',
--     logoff_gmt_create STRING COMMENT '注销时间',
--     logoff_operater_id STRING COMMENT '注销操作来源',
--     mobile_current_mbr_id_list STRING COMMENT '手机号当前会员ID',
--     rule_code STRING COMMENT '策略号',
--     `type` STRING COMMENT '处置类型',
--     type_name STRING COMMENT '处置名称',
--     rule_desc STRING COMMENT '策略说明',
--     gmt_create STRING COMMENT '生效时间',
--     gmt_create_dt STRING COMMENT '生效时间',
--     expire_time STRING COMMENT '过期时间',
--     expire_time_dt STRING COMMENT '过期时间',
--     score STRING COMMENT '风险分',
--     black_days STRING COMMENT '处置天数',
--     prompt STRING,
--     status STRING COMMENT '状态',
--     source_type STRING COMMENT '来源',
--     risk_info STRING COMMENT '风险信息',
--     rule_feature STRING COMMENT '策略特征',
--     handle_process STRING COMMENT '处置流程',
--     extra_data STRING,
--     valid STRING COMMENT '是否生效',
--     is_rule_valid STRING COMMENT '是否命中策略'
-- )
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='黑产处置');


