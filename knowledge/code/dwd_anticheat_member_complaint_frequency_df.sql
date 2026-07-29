--odps sql 
--********************************************************************--
--创建时间:2022-12-06 15:53:07
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_member_complaint_frequency_df PARTITION (ds='${today}')
SELECT 
    -- member_id,
    member_phone,
    SUM(IF(to_char(to_date(basic.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') > to_char(dateadd(to_date('${today}','yyyymmdd'), -1 ,'yyyy'),'yyyymmdd') AND basic.type2_name <> '重复投诉',1,0)) AS complaint_frequency,
    -- SUM(IF(ext.malicious_complaint_flag = 0,0,1)) as malice_complaint_frequency,
    SUM(if(basic.type2_name = '恶意投诉' , 1 , 0)) as malice_complaint_frequency,
    MAX(to_date(basic.create_time,'yyyy-mm-dd hh:mi:ss')) AS last_complaint_time,
    GETDATE() AS etl_time,
    MAX(to_date(basic.update_time,'yyyy-mm-dd hh:mi:ss')) AS last_update_time
FROM (
    SELECT 
        -- member_id,
        member_phone
        ,id
        ,create_time
        ,update_time
        ,t2.type4_id            -- 4级投诉类型
        ,t2.type4_name          -- 4级投诉类型名称
        ,COALESCE(t2.type3_id,t3.type3_id)                                 AS type3_id    -- 3级投诉类型
        ,COALESCE(t2.type3_name,t3.type3_name)                             AS type3_name  -- 3级投诉类型名称
        ,COALESCE(t2.type2_id,t3.type2_id,t4.type2_id)                     AS type2_id    -- 2级投诉类型
        ,COALESCE(t2.type2_name,t3.type2_name,t4.type2_name)               AS type2_name  -- 2级投诉类型名称
        ,COALESCE(t2.type1_id,t3.type1_id,t4.type1_id,t5.type1_id)         AS type1_id    -- 1级投诉类型
        ,COALESCE(t2.type1_name,t3.type1_name,t4.type1_name,t5.type1_name) AS type1_name  -- 1级投诉类型名称
    FROM udi.ods_cem_trd_ticket_basic_message_hh_df msg
    LEFT JOIN (
        SELECT
            type4.id       AS type4_id        -- 4级类型id
            ,type4.name    AS type4_name      -- 4级类型名称
            ,type4.level                      -- 类型层级
            ,type3.id      AS type3_id        -- 3级类型id
            ,type3.name    AS type3_name      -- 3级类型名称
            ,type2.id      AS type2_id        -- 2级类型id
            ,type2.name    AS type2_name      -- 2级类型名称
            ,type1.id      AS type1_id        -- 2级类型id
            ,type1.name    AS type1_name      -- 2级类型名称
            ,type4.ds
        FROM udi.ods_cem_trd_complaint_type_message_hh_df AS type4
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type3
        ON type4.parent_id=type3.id
        AND type4.ds=type3.ds
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type2
        ON type3.parent_id=type2.id
        AND type3.ds=type2.ds
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type1
        ON type2.parent_id=type1.id
        AND type2.ds=type1.ds
        WHERE type4.level='4'
        AND type3.level='3'
        AND type2.level='2'
        AND type1.level='1'
        )t2 --4级工单类型数据
    ON msg.complaint_type = t2.type4_id
    AND to_char(to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') = t2.ds
    LEFT JOIN (
        SELECT
            type3.id           AS type3_id      -- id
            ,type3.name        AS type3_name    -- 类型名称
            ,type3.level                        -- 类型层级
            ,type3.parent_id                    -- 父级id
            ,type2.id          AS type2_id      -- 2级类型id
            ,type2.name        AS type2_name    -- 2级类型名称
            ,type1.id          AS type1_id      -- 2级类型id
            ,type1.name        AS type1_name    -- 2级类型名称
            ,type3.ds
        FROM udi.ods_cem_trd_complaint_type_message_hh_df AS type3
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type2
        ON type3.parent_id=type2.id
        AND type3.ds=type2.ds
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type1
        ON type2.parent_id=type1.id
        AND type2.ds=type1.ds
        WHERE type3.level='3'
        AND type2.level='2'
        AND type1.level='1'
        )t3 --3级工单类型数据
    ON msg.complaint_type = t3.type3_id
    AND to_char(to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') = t3.ds
    LEFT JOIN (
        SELECT
            type2.id     AS type2_id       -- 2级类型id
            ,type2.name  AS type2_name     -- 2级类型名称
            ,type1.id    AS type1_id       -- 2级类型id
            ,type1.name  AS type1_name     -- 2级类型名称
            ,type2.ds
        FROM udi.ods_cem_trd_complaint_type_message_hh_df AS type2
        Left JOIN udi.ods_cem_trd_complaint_type_message_hh_df AS type1
        ON type2.parent_id=type1.id
        AND type2.ds=type1.ds 
        WHERE type2.level='2'
        AND type1.level='1'
        )t4 --2级工单类型数据
    ON msg.complaint_type = t4.type2_id
    AND to_char(to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') = t4.ds
    LEFT JOIN (
        SELECT
            type1.id          AS type1_id        -- id
            ,type1.name       AS type1_name      -- 类型名称
            ,type1.level                         -- 类型层级
            ,type1.parent_id                     -- 父级id
            ,type1.ds
        FROM udi.ods_cem_trd_complaint_type_message_hh_df AS type1
        WHERE type1.level='1'
        )t5 --1级工单类型数据
    ON msg.complaint_type = t5.type1_id
    AND to_char(to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') = t5.ds
    WHERE msg.ds = '${today}'
        -- AND msg.member_phone = '18207172723'
    ) basic
GROUP BY member_phone
-- ,member_id
;

