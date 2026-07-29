--odps sql 
--********************************************************************--
--创建时间:2026-02-26 10:20:06
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with act_mbr AS (
	SELECT 
        a.id,
        COALESCE(b.mbr_id, a.mbr_id) AS mbr_id,  -- 优先取关联后的mbr_id
        a.ds,
        replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) AS STRING ),'-','') AS use_date -- 特征表需要取的业务日期
    FROM (
        SELECT 
            di.id,
            di.mbr_id,
            di.ds
        FROM udi.ods_cdp_segmentations_detail_di_new di
        WHERE 
			di.id in (1022356, 1022357, 1022358, 1022359, 1022360, 1022355) -- 人群包
			AND di.ds = '20260130'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid  -- 确保唯一性
    ) b ON a.mbr_id = b.unionid
),

table1 AS (
	SELECT 
		a.mbr_id,
		a.ds,
		a.id,
		a.use_date,
		sum(if(c.mbr_id is not null,1,0)) AS consume_times,
		if(sum(if(c.mbr_id is not null,1,0))>0,1,0) AS label -- 正负样本划分，发券日开始后一周有出单为正
	FROM act_mbr a
    LEFT JOIN (
		SELECT * 
		FROM edw_prd.dws_mbr_pos_bill_di 
		WHERE ds > '20260101'
		) c
    ON a.mbr_id = c.mbr_id 
        AND TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd') -- 发券后6天内
	GROUP BY a.mbr_id, a.ds, a.id,use_date
),

table2 AS (  -- 最终合并结果
    SELECT * FROM table1
),

city AS (
	SELECT
		city_name,
		max(area_city_id) AS area_city_id
	FROM cmdm.dim_pub_store_basic
	WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")
	GROUP BY city_name
),

pro AS (
	SELECT
		province_name,max(pro_id) AS pro_id
	FROM cmdm.dim_pub_store_basic
	WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")
		and pro_id is not null 
	GROUP BY province_name
)

INSERT OVERWRITE TABLE  alg_prd_dev.dwd_mbr_uplift_model_gitlab_test PARTITION (ds='${bizdate}')

SELECT 
	-- ID相关字段
	a.mbr_id,
	a.id,
	a.label,
	if(id='1022355',0,1) AS treatment, -- 划分对照组和实验组，对照组为102235，其他为实验组  
	-- 会员等级
	CASE 
		when c.mbr_level_name = '红海' THEN 1
		when c.mbr_level_name = '银海' THEN 2
		when c.mbr_level_name = '金海' THEN 3
		when c.mbr_level_name = '黑海' THEN 4
		else 5
	END AS mbr_level_name,  -- 会员等级
	-- 金额相关
	c.avg_money,
	c.avg_reduce_money, 
	account_money,  -- 客单价
	account_money_3,
	max_account_money,
	account_money_psd,
	reduce_money,
	average_reduce_money,
	max_reduce_money,
	-- 时间相关字段
	reg_time,
	d.last_expense_time,
	d.df_last_expense_time,
	a.ds AS send_time_day,
	-- 计数相关字段
	bill_count,  -- 完单量
	bill_count_3,
	bill_cycle,
	dissipate_psd,
	-- 布尔标识（已转成0/1）
	if(if_silent='是',1,0) AS if_silent,  -- 是否沉默会员
	if(if_lower_price='是',1,0) AS if_lower_price,
	if(if_awaken='是',1,0) AS if_awaken,  --是否唤醒会员
	if(if_silent_1='是',1,0) AS if_silent_1,
	if(if_silent_2='是',1,0) AS if_silent_2,
	-- 菜品相关
	dish_code,
	-- 优惠券相关
	coupons_count,
	hx_pro,
	min_coupons,
	min_coupons_hx,
	min_coupons_hx_pro,
	max_coupons,
	max_coupons_hx,
	max_coupons_hx_pro,
	reduce_money_book_pro,
	-- 消费行为相关
	bill_pre_pro,
	reduce_money_pro,
	-- 时间维度（消费习惯）
	d.last_m,
	d.last_q,
	d.last_dw,
	CAST(d.last_wk AS INT) AS last_wk,
	-- 地区相关
	b1.area_city_id AS last_city,
	d1.pro_id,
	c1.area_city_id AS usually_city,
	-- 频率相关
	d.most_fre_m,
	d.m_ar_times,
	d.most_freq_q,
	d.q_ar_times,
	d.most_freq_w,
	d.w_ar_times,
	d.usually_city_times,
	-- 折扣相关
	d.avg_discount,
	d.avg_person,
	d.median_person,
	d.min_account,
	d.max_account,
	d.median_account,
	d.min_reduce,
	d.max_reduce,
	d.median_reduce,
	d.avg_discount_2,
	d.avg_per_discount_2,
	d.avg_per_account_2,
	-- 是否企微
	d.is_qw,
	-- 多周期统计字段
	d2.one_month_consume_times,
	d2.one_month_avg_account,
	one_m_avg_discount,
	three_month_consume_times,
	three_month_avg_account,
	three_m_avg_discount,
	six_month_consume_times,
	six_month_avg_account,
	six_m_avg_discount,
	one_year_consume_times,
	one_year_avg_account,
	one_year_avg_discount,
	two_year_consume_times,
	two_y_avg_account,
	two_y_avg_discount,
	three_year_consume_times,
	three_year_avg_account,
	d2.three_year_avg_discount
FROM table2 a
LEFT JOIN alg_prd.dwd_mbr_marketing_df c 
	ON a.mbr_id = c.mbr_id 
		AND c.ds = a.use_date 
		AND c.is_emp IS NULL  
		AND c.is_hkh = 0 
		AND c.ds in (select use_date from table2 GROUP BY use_date)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d 
	ON a.mbr_id = d.mbr_id 
		AND d.ds = a.use_date  
		AND d.ds in (select use_date from table2 GROUP BY use_date) 
LEFT join city b1 ON d.city_name = b1.city_name
LEFT join city c1 ON d.usually_city = c1.city_name
LEFT join pro d1 ON d.province_name = d1.province_name
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_1 d2 
	ON a.mbr_id = d2.mbr_id 
		AND d2.ds = a.use_date
		AND d2.ds in (select use_date from table2 GROUP BY use_date) 
;