--@exclude_input=
--odps sql 
--********************************************************************--
--创建时间:2022-11-30 15:54:10
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE table alg_prd.dwd_anticheat_ticket_detail_hh_df PARTITION (ds='${today}')
SELECT 
	uuid()
	,msg.ticket_id				-- 工单编号
	,msg.complaint_channel		-- 创建渠道
	,msg.create_time			-- 创建时间
	,IF (ticket_status = '27602',msg.update_time, "未完结" ) AS task_end_time -- 任务完结时间
	,COALESCE(t2.store_old_code,store.store_code,store2.store_code,msg.store_id) store_id				-- 门店id
	,COALESCE(t2.store_old_name,store.store_name,store2.store_name,msg.store_message) as store_name			-- 门店名称（对内）
	,COALESCE(store.manager_name,store2.manager_name) as manager_name			-- 店经理姓名
	,COALESCE(store.manager_fmy_name,store2.manager_fmy_name) as manager_fmy_name		-- 家族长姓名
	,COALESCE(store.manager_region_name,store2.manager_region_name) as manager_region_name	-- 所属大区
	,trd.buss_table_exclude_empl				-- 营业桌数
	,IF(trd.buss_table_exclude_empl>0,'营业','非营业') as store_status_name	-- 营业状态
	,msg.ticket_content			-- 问题描述
	,ext.handle_result			-- 处理结果
	,if(ext.paid_flag = 0,'否','是') AS paid_flag	-- 是否赔付
	,ext.paid_amount			-- 赔付金额
	,if(ext.reject_flag = 0,'否','是') AS 			-- 是否曾被驳回
	,ext.reject_reason			-- 驳回原因
	,CASE 
		WHEN COALESCE(t2.type1_name,t3.type1_name,t4.type1_name,t5.type1_name) IN ("其他部门","嗨捞送","无效投诉")
		OR COALESCE(t2.type2_name,t3.type2_name,t4.type2_name) IN ("特殊案例")
		OR COALESCE(t2.type3_name,t3.type3_name) IN ("网络问题","产品定价","不好吃") THEN "否"
		ELSE "是"
	END AS is_count  		-- 是否计数
	,t2.type4_id            -- 4级投诉类型
    ,t2.type4_name          -- 4级投诉类型名称
    ,COALESCE(t2.type3_id,t3.type3_id)                                 AS type3_id    -- 3级投诉类型
    ,COALESCE(t2.type3_name,t3.type3_name)                             AS type3_name  -- 3级投诉类型名称
    ,COALESCE(t2.type2_id,t3.type2_id,t4.type2_id)                     AS type2_id    -- 2级投诉类型
    ,COALESCE(t2.type2_name,t3.type2_name,t4.type2_name)               AS type2_name  -- 2级投诉类型名称
    ,COALESCE(t2.type1_id,t3.type1_id,t4.type1_id,t5.type1_id)         AS type1_id    -- 1级投诉类型
    ,COALESCE(t2.type1_name,t3.type1_name,t4.type1_name,t5.type1_name) AS type1_name  -- 1级投诉类型名称
	-- 工单一级分类
	-- 工单二级分类
	-- 工单三级分类
	-- 工单四级分类
	-- 首次解决时间
	,if(msg.call_back_flag=0,'否','是')	AS call_back_flag		-- 是否需要回访
	,nvl(freq.complaint_frequency,0) AS complaint_frequency		-- 投诉总次数
	,nvl(freq.malice_complaint_frequency,0) AS malice_complaint_frequency-- 恶意投诉次数
	,msg.member_phone				-- 会员电话
	,decode(msg.member_level,'1','红海','2','银海','3','金海','4','黑海','其他') as member_level				-- 会员等级
	,msg.member_name				-- 会员昵称
	-- 店经理回复时长
	-- 店经理回复是否超时
	,regexp_substr(msg.handler,'齐蕾|蒋翱翔|李文学|王薇薇|郭晋芳|马风娟|张李妹') as customer_service			-- 下发客服
	,IF (ticket_status = '27602',datediff(to_date(msg.update_time,'yyyy-mm-dd hh:mi:ss'),to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'hh')/24, "未完结" ) 
		AS task_end_duration 		-- 完结时长（天）
	,GETDATE()
	,msg.ticket_type
FROM (
	SELECT 
		id,
		ticket_id,
		tenant_code,
		ticket_status,
		channel_type,
		ticket_template_id,
		bus_type,
		source,
		creator,
		handler,
		member_id,
		member_name,
		member_phone,
		member_level,
		member_surname,
		if( store_message regexp '^[0-9]{6}' = TRUE , split(store_message,'-')[0],store_id) as store_id,
		if(store_message regexp '^[0-9]{6}' = TRUE , split(store_message,'-')[1] , replace(split(store_message,'\\(')[1],')','') ) AS store_message,
		complaint_channel,
		complaint_type,
		handle_type,
		ticket_content,
		ticket_type,
		complaint_time,
		call_back_flag,
		no_call_back_mobile,
		parent_ticket_id,
		create_time,
		to_char(to_date(create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') as create_date,
		update_time,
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
LEFT JOIN (
	SELECT 
		basic_message_id	-- 工单基础信息表id
		,update_time		-- 更新时间
		,handle_result		-- 处理结果
		,tally_flag			-- 是否计数
		,paid_flag			-- 是否涉及赔付
		,paid_amount		-- 赔付金额
		,reject_flag		-- 是否驳回
		,reject_reason		-- 驳回原因
		,malicious_complaint_flag	-- 是否恶意投诉
		,reply_timeout_flag			-- 是否回复超时
	FROM (
		SELECT 
			basic_message_id-- 工单基础信息表id
			,update_time	-- 更新时间
			,handle_result	-- 处理结果
			,tally_flag		-- 是否计数
			,paid_flag		-- 是否涉及赔付
			,paid_amount	-- 赔付金额
			,reject_flag	-- 是否驳回
			,reject_reason	-- 驳回原因
			,malicious_complaint_flag	-- 是否恶意投诉
			,reply_timeout_flag			-- 是否回复超时
			,ROW_NUMBER() OVER(PARTITION BY basic_message_id ORDER BY update_time DESC) AS rn 
		FROM udi.ods_cem_trd_ticket_ext_message_hh_di 
		WHERE ds = '${today}'
		)ext 
		WHERE rn=1
	) ext 
ON msg.id = ext.basic_message_id
LEFT JOIN (
	SELECT 
		member_phone,					--会员id
		complaint_frequency,		--最近一年投诉次数
    	malice_complaint_frequency,	--最近一年恶意投诉次数
		ds
	FROM alg_prd.dwd_anticheat_member_complaint_frequency_df
	WHERE ds = '${today}'
	) freq
ON msg.member_phone = freq.member_phone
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
LEFT JOIN (
    SELECT 
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name,
        use_date,
        NVL(lose_date,'99999999') AS lose_date
    FROM udi.manual_feishu_jm_store_mapping 
) t2 ON store.store_code = t2.store_new_code
    -- AND msg.create_date >= t2.use_date 
    -- AND msg.create_date <= t2.lose_date
LEFT JOIN (
	SELECT 
		store_code,						-- 门店编码
		SUM(CASE 
                WHEN discount_code IN ('50','80') THEN 0
                ELSE table_num
            END) AS buss_table_exclude_empl,-- 营业桌数(不含员工餐)
		ds
	FROM edw_prd.dws_trd_bus_discount_assess_di 
	GROUP BY store_code,ds
	)trd 
ON store.store_code = trd.store_code
AND msg.create_date = trd.ds
WHERE msg.ds = '${today}'
AND nvl(msg.store_id,'') !=  '300101' -- 剔除测试门店
;

-- SELECT 
-- 	distinct
-- 	reject_flag	-- 是否驳回
-- FROM udi.ods_cem_trd_ticket_ext_message_hh_di 
-- WHERE ds = '${today}'

-- SELECT  distinct split(store_message,'-')[0],store_message  FROM udi.ods_cem_trd_ticket_basic_message_hh_df where ds=20221207

-- SELECT  distinct REGEXP_SUBSTR (store_message,'^[0-9]{6}'),store_message  FROM udi.ods_cem_trd_ticket_basic_message_hh_df where ds=20221207

-- select * FROM udi.ods_cem_trd_ticket_basic_message_hh_df  msg
-- LEFT JOIN (
-- 	SELECT * 
-- 	FROM udi.ods_cem_trd_ticket_ext_message_hh_di 
-- 	WHERE ds = '${today}'
-- ) ext 
-- ON msg.id = ext.basic_message_id
-- where msg.ds='${today}' 
-- AND msg.ticket_id = '2500000114397553'
-- -- AND store_id = '300101'
-- AND to_char(to_date(msg.create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymmdd') = '20221213'
-- AND nvl(store_id,'') !=  '300101'


-- SELECT * FROM alg_prd.dwd_anticheat_ticket_detail_hh_df WHERE ds=20221214 
-- and to_char(to_date(create_time,'yyyy-mm-dd hh:mi:ss'),'yyyymm') = '202212'
