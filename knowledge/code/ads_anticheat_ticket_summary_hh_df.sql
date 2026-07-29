--odps sql 
--********************************************************************--
--创建时间:2022-12-13 11:04:26
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_anticheat_ticket_summary_hh_df PARTITION (ds='${today}')
SELECT 
    UUID() as data_id,
    ds as adb_time,
    trd.store_code,
    trd.store_name,
    trd.buss_table_exclude_empl,
    count_times,
    GETDATE()
FROM (
    SELECT 
        store_code,						-- 门店编码
        store_name,
        SUM(CASE 
                WHEN discount_code IN ('50','80') THEN 0
                ELSE table_num
            END) AS buss_table_exclude_empl,-- 营业桌数(不含员工餐)
        ds
    FROM edw_prd.dws_trd_bus_discount_assess_di 
    WHERE ds>=20220101
    GROUP BY store_code,ds,store_name
    ) trd 
LEFT JOIN (
    SELECT 
        a.store_code,
        a.store_name,
        a.create_date,
        SUM(nvl(a.is_count,0)) AS count_times
    FROM (
        SELECT 
            uuid()
            ,msg.ticket_id				-- 工单编号
            ,COALESCE(store.store_code,store2.store_code) as store_code
            ,msg.store_id				-- 门店id
            ,msg.store_message
            ,COALESCE(store.store_name,store2.store_name,msg.store_message) as store_name			-- 门店名称（对内）
            ,CASE 
                WHEN COALESCE(t2.type1_name,t3.type1_name,t4.type1_name,t5.type1_name) IN ("其他部门","嗨捞送","无效投诉")
                OR COALESCE(t2.type2_name,t3.type2_name,t4.type2_name) IN ("特殊案例")
                OR COALESCE(t2.type3_name,t3.type3_name) IN ("网络问题","产品定价","不好吃") THEN 0
                ELSE 1
            END AS is_count  		-- 是否计数
            ,t2.type4_id            -- 4级投诉类型
            ,t2.type4_name          -- 4级投诉类型名称
            ,COALESCE(t2.type3_id,t3.type3_id)                                 AS type3_id    -- 3级投诉类型
            ,COALESCE(t2.type3_name,t3.type3_name)                             AS type3_name  -- 3级投诉类型名称
            ,COALESCE(t2.type2_id,t3.type2_id,t4.type2_id)                     AS type2_id    -- 2级投诉类型
            ,COALESCE(t2.type2_name,t3.type2_name,t4.type2_name)               AS type2_name  -- 2级投诉类型名称
            ,COALESCE(t2.type1_id,t3.type1_id,t4.type1_id,t5.type1_id)         AS type1_id    -- 1级投诉类型
            ,COALESCE(t2.type1_name,t3.type1_name,t4.type1_name,t5.type1_name) AS type1_name  -- 1级投诉类型名称
            ,create_date
        FROM (
            SELECT 
                id,
                ticket_id,
                complaint_type,
                nvl(REGEXP_SUBSTR(store_message,'^[0-9]{6}'),store_id) as store_id,
                if(store_message regexp '^[0-9]{6}' = TRUE , split(store_message,'-')[1] , replace(split(store_message,'\\(')[1],')','') ) AS store_message,
                to_char(to_date(create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') as create_date,
                ds
            FROM udi.ods_cem_trd_ticket_basic_message_hh_df 
            )msg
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
        AND msg.create_date = t2.ds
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
        AND msg.create_date = t3.ds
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
        AND msg.create_date = t4.ds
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
        AND msg.create_date = t5.ds
        LEFT JOIN(
            SELECT 
                store_code,				-- 门店编码
                store_name,				-- 门店名称
                store_no,				-- 门店号
                store_status_name,		-- 门店营业状态
                manager_name,			-- 店经理
                manager_fmy_name,		-- 家族长
                manager_region_name,	-- 所属大区
                ds
            FROM cmdm.dim_pub_store_basic 
            WHERE ds <= '${bizdate}'
            UNION ALL 
            SELECT 
                store_code,				-- 门店编码
                store_name,				-- 门店名称
                store_no,				-- 门店号
                store_status_name,		-- 门店营业状态
                manager_name,			-- 店经理
                manager_fmy_name,		-- 家族长
                manager_region_name,	-- 所属大区
                '${today}' as ds
            FROM cmdm.dim_pub_store_basic 
            WHERE ds = '${bizdate}'
            )store 
        ON msg.store_id = store.store_no
        AND msg.create_date = store.ds
        LEFT JOIN(
            SELECT 
                store_code,				-- 门店编码
                store_name,				-- 门店名称
                store_no,				-- 门店号
                store_status_name,		-- 门店营业状态
                manager_name,			-- 店经理
                manager_fmy_name,		-- 家族长
                manager_region_name,	-- 所属大区
                ds
            FROM cmdm.dim_pub_store_basic 
            WHERE ds <= '${bizdate}'
            UNION ALL 
            SELECT 
                store_code,				-- 门店编码
                store_name,				-- 门店名称
                store_no,				-- 门店号
                store_status_name,		-- 门店营业状态
                manager_name,			-- 店经理
                manager_fmy_name,		-- 家族长
                manager_region_name,	-- 所属大区
                '${today}' as ds
            FROM cmdm.dim_pub_store_basic 
            WHERE ds = '${bizdate}'
            )store2
        ON msg.store_message = store2.store_name
        AND msg.create_date = store2.ds
        WHERE msg.ds = '${today}'
        AND nvl(msg.store_id,'') !=  '300101' -- 剔除测试门店
        )a 
        GROUP BY 
            a.store_code,
            a.store_name,
            a.create_date
    )ticket
ON (trd.store_code = ticket.store_code OR trd.store_name = ticket.store_name)
AND trd.ds = ticket.create_date