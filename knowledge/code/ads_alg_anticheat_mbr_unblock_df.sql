--@exclude_input=alg_prd.dwd_alg_anticheat_mbr_unblock_di
--@exclude_input=alg_prd.ads_mbr_unblock_di
--odps sql 
--********************************************************************--
--创建时间:2025-05-12 18:14:39
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH mbr_unblock as (
    SELECT   
        t.member_id         								--会员账号
        ,t1.name 							AS opt_name 	--操作人   --潜在5，正常0，注销2，禁用3，作废4 1删除
        ,t.gmt_create        								--解封时间
        ,t.comments          								--解封原因
        ,etl_date
    FROM    (SELECT operater_id
                ,subject
                ,member_id
                ,comments
                ,gmt_create
                ,etl_date
            FROM  udi.ods_mbr_member_opt_log_df  
            WHERE ds >= '${bizdate}' 
            AND ((subject = 'STATUS'
            AND value_before = 3
            AND value_after = 0
            AND STATUS = 0) OR (subject = 'FREEZE' AND value_after = 0))
            ) t
    LEFT JOIN 
            (SELECT id
                ,name
                ,ds
            FROM   udi.ods_mbr_oauth_user_df
            WHERE  ds = '${bizdate}'
            ) t1
    ON      t.operater_id = t1.id
AND     TO_CHAR(t.gmt_create, 'yyyymmdd') = t1.ds 
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_mbr_unblock_df PARTITION(ds='${bizdate}')
SELECT 
    member_id
    ,mbr_mobile
    ,mbr_level_name
    ,mbr_discnt_name
    ,case when is_black=1 THEN black_type_name
        when logoff_gmt_create is not null then '注销'
        else mbr_status_name end mbr_status_current
    ,belong_store_name
    ,is_stu
    ,0 score
    ,0 remain
    ,opt_name
    ,gmt_create
    ,comments
FROM mbr_unblock a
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


-- DROP TABLE alg_prd.ads_alg_anticheat_mbr_unblock_df;
-- CREATE TABLE IF NOT EXISTS ads_alg_anticheat_mbr_unblock_df(
-- 	member_id STRING COMMENT '会员账号',
--     mbr_mobile STRING COMMENT '会员手机号',
--     mbr_level_name STRING COMMENT '会员等级',
--     mbr_discnt_name STRING COMMENT '折扣信息',
--     mbr_status_current STRING COMMENT '会员当前状态',
--     belong_store_name STRING COMMENT '归属门店',
--     is_stu STRING COMMENT '是否大学生',
--     score BIGINT COMMENT '历史捞币',
--     remain BIGINT COMMENT '剩余捞币',
--     opt_name STRING COMMENT '操作人',
--     gmt_create DATETIME COMMENT '解封时间',
--     comments STRING COMMENT '解封原因'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='解封会员账号报表');