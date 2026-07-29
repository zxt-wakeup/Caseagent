--odps sql 
--********************************************************************--
--创建时间:2021-11-17 18:41:13
--创建者:郭婧 
--所属主题：交易域
--功能说明：模型缓冲层-交易域-支付账单事实表模型表
--加工逻辑：支付账单事实表模型表
--参考：fct_trd_pay_df
--影响说明：只回刷当月数据
--修改说明：
--注意事项：回刷2023年4月份之前历史数据需调整是否包间收入取值逻辑，详情看是否包间取值逻辑部分（原因说明：dim_pub_store_table修改逻辑后未重刷2023年4月之前历史数据）
-- 20240423 张笑雨 加盟店逻辑适配修改
--修改时间          修改人          修改内容
--********************************************************************--
--20220216		   孟山峰		   修改账单表的时间过滤条件，以便于刷数操作。
--create table uat.cym_0801 AS
--SELECT *
--FROM alg_prd.dwd_trd_pos_bill_di_dev
--WHERE ds >= '20250701'
--;

set odps.sql.type.system.odps2 = true;
set odps.instance.priority=9;
INSERT OVERWRITE TABLE alg_prd.dwd_trd_pos_bill_di_dev PARTITION (ds)
SELECT DISTINCT 
	 t_pos.id	 				 									AS 	pos_id	 			--pos_id
	,COALESCE(t.store_old_code,t_store.store_code,t_golbal_store.store_code) 	 		 			AS 	store_code			--店铺编码
	,COALESCE(t.store_old_name,t_store.store_name,t_golbal_store.store_name) 	 		 		    AS 	store_name			--店铺名称
	,FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT))	 		AS  open_time			--开台时间
	,FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT))	 		AS  bill_time			--结账时间
	,FROM_UNIXTIME(CAST(t_pos.clear_time / 1000 AS BIGINT))	 		AS  clear_time			--清台时间
	,TO_DATE(busi_date, 'yyyy-mm-dd')						 		AS  busi_date   		--营业日期
	,FROM_UNIXTIME(CAST(t_pos.create_time / 1000 AS BIGINT))	 	AS  create_time			--创建时间
	,FROM_UNIXTIME(CAST(t_pos.modify_time / 1000 AS BIGINT))	 	AS  modify_time			--修改时间
	,FROM_UNIXTIME(CAST(t_pos.ts / 1000 AS BIGINT))	 			 	AS  ts					--时间戳
	,t_pos.bill_no	 			    								AS 	bill_no	 			--账单编号
	,CASE WHEN (TRIM(t_pos.member_id) = 'CUSTOMER-USE-FANS-MEMBER_PAY'
                 OR TRIM(t_pos.member_id) =''
                 OR LENGTH(t_pos.member_id)>30)
   			 THEN NULL 
     ELSE t_pos.member_id
	 END 			 		    									AS 	mbr_id	 			--消费会员ID
	,t_store.store_nickname	 	  									AS 	store_nickname	 	--门店别名
	,t_pos.bill_status	 		  									AS 	bill_status	 		--整单状态（多种状态的组合，打折、免单、抹零、奉送、退菜等，中间逗号隔开）
	,t_pos.pay_status			   									AS 	pay_status	 		--账单支付状态	
	,t_pos.combine_table_status	    								AS 	combine_status 		--并台状态,0:未合并,1:子桌台,2:父桌台
	,t_pos.is_daily_summary	 										AS 	daily_status	 	--日结状态0,未日结1，日结中，2已经日结
	,t_pos.sales_mode	 		   									AS 	sales_mode	 		--销售模式（1=堂吃，2=外卖，3=外送）
	,t_pos.bill_remark	 		 									AS 	bill_remark	 		--整单备注
	,t_pos.table_no	 			   									AS 	table_no	 		--桌位名称
	,t_pos.parent_id	 		   									AS 	parent_id	 		--父桌台
	,t_pos.table_split_no	 	    								AS 	table_split_no		--子桌台编号
	,t_emp_bill.employee_code     									AS  account_emp_id		--结账服务员ID
	,t_emp_bill.employee_name	 									AS 	account_emp_name	--结账服务员姓名
	,t_emp_discount.employee_code									AS 	discount_emp_id	 	--优惠服务员ID
	,t_emp_discount.employee_name									AS 	discount_emp_name	--优惠服务员姓名
	,t_emp_waiter.employee_code                						AS 	stand_emp_id	 	--看台服务员ID
	,t_emp_waiter.employee_name	 									AS 	stand_emp_name	 	--看台服务员姓名
	,CASE 
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '08:00' AND '13:59' THEN '08:00-13:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '14:00' AND '16:59' THEN '14:00-16:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '17:00' AND '21:59' THEN '17:00-21:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') > '21:59' 
					OR TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') < '08:00'
				THEN '22:00-(次)07:59' 
	  END 																		AS 	time_region			--开台时间四个时段
	,DATEPART(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH')	 	AS 	time_slot	 		--分24小时
	-- ,NVL(t_table.is_area_room,0) AS is_area_room -- 回刷2023年4月份历史数据使用此取值方式
	-- ,COALESCE(t_table.is_area_room,t_table2.is_area_room,0)          			AS  is_area_room    	--是否包间(1是 0否)
	,COALESCE(CASE WHEN t_table.table_type = '雅间' THEN 1 ELSE 0 END
		,CASE WHEN t_table2.table_type = '雅间' THEN 1 ELSE 0 END
		,0)          			AS  is_area_room    	--是否包间(1是 0否)
	,NVL(t_discount.is_emp,0)  													AS  is_empl_dining  	--是否员工餐(1是 0否)
	,CASE -- 港澳台大学生支付宝优惠
		WHEN nvl(t_store.store_type,t_golbal_store.store_type) = '非大陆' 
			AND nvl(t_store.country_name,t_golbal_store.country_name) RLIKE '中国' THEN 	CASE
															WHEN pmod(datediff(TO_DATE(busi_date, 'yyyy-mm-dd'),TO_DATE('20180101','yyyymmdd')) + 1,7) IN (0,6) 
																AND nvl(t_store.store_name,t_golbal_store.store_name) RLIKE '香港|澳门'
																AND (DATEPART(FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)), 'HH') >= 22
														            OR DATEPART(FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)), 'HH') <= 7) THEN NVL(hmt_coupon.is_coupon,0)
															-- 港澳台工作日是否大学生优惠
															WHEN pmod(datediff(TO_DATE(busi_date, 'yyyy-mm-dd'),TO_DATE('20180101','yyyymmdd')) + 1,7) NOT IN (0,6)
														        AND nvl(t_store.store_name,t_golbal_store.store_name) RLIKE '香港|澳门'
														        AND (DATEPART(FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)), 'HH') <= 17 
														        	OR  TO_CHAR(FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)), 'HH') >= 22 
														            OR TO_CHAR(FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)), 'HH') <= 7) THEN NVL(hmt_coupon.is_coupon,0)
														    ELSE 0
														END 
		-- 台湾不参与大学生支付宝活动
		WHEN nvl(t_store.country_name,t_golbal_store.country_name) RLIKE '台湾' THEN 0
		-- 大陆门店大学生支付宝优惠
		ELSE CASE 
				WHEN CASE -- 20221201至20221203,POS系统无法进行大学生优惠打折,数据中台对数据进行修正
						WHEN t_special_stores.is_special='1' AND t_discount.reason LIKE'%大学生%' and t_discount.discount_rate in(69,88) THEN 1 
						ELSE COALESCE(t_coupon.is_coupon,0)		
					END = 0 AND CAST(COALESCE(t_coupon.coupon_discount,t_discount.discount_rate,0) AS DOUBLE) = 69 AND (
						(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)) >= '2022-12-01 00:00:00' 
							AND FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)) <= '2022-12-01 01:00:00')
			           OR  (FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)) >= '2022-12-02 22:00:00' 
			           		AND FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)) <= '2022-12-03 07:00:00')
					) THEN NVL(ustu_discount.is_coupon,0)
				-- 大陆正常打大学生支付宝优惠
				ELSE CASE 
						WHEN t_special_stores.is_special='1' AND t_discount.reason LIKE'%大学生%' and t_discount.discount_rate in(69,88) THEN 1 
						ELSE COALESCE(t_coupon.is_coupon,0)		
					END
			END
	END AS  is_ustu_discount --是否大学生优惠支付(1是 0否)
	,NVL(t_abnormal.is_free_charge,0)											AS 	is_free_charge 		--是否免1是 0否)
	,NVL(t_abnormal.is_discount,0) 												AS 	is_discount 		--是否(1是 0否)
	,NVL(t_give.is_give,0) 														AS 	is_give 			--是否奉送(1是 0否)
	,CASE WHEN t_pos.is_aa='Y' THEN 1 ELSE 0 END 								AS 	is_aa				--是否AA(10否)
	,CAST(NVL(t_coupon.coupon_discount,'0')AS DOUBLE) 	    				    AS 	coupon_discount	 	--礼券折扣率
	,CAST(NVL(t_discount.discount_rate,'0') AS DOUBLE)							AS 	code_discount	 	--编码折扣率
  	,CASE 
        WHEN nvl(t_store.store_type,t_golbal_store.store_type)  = '非大陆' AND nvl(t_store.country_name,t_golbal_store.country_name) RLIKE '香港|澳门' THEN CAST(COALESCE(hmt_coupon.discount_rate,t_discount.discount_rate,0) AS DOUBLE)
        WHEN CASE 
                WHEN t_special_stores.is_special='1' AND t_discount.reason LIKE'%大学生%' and t_discount.discount_rate in(69,88) THEN 1 
                ELSE COALESCE(t_coupon.is_coupon,0)		
            END = 0 AND CAST(COALESCE(t_coupon.coupon_discount,t_discount.discount_rate,0) AS DOUBLE) = 69 AND (
                (FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)) >= '2022-12-01 00:00:00' AND FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)) <= '2022-12-01 01:00:00')
            OR  (FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)) >= '2022-12-02 22:00:00' AND FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT)) <= '2022-12-03 07:00:00')
                ) THEN NVL(ustu_discount.discount_rate,0)
        ELSE CAST(COALESCE(t_coupon.coupon_discount,t_discount.discount_rate,0) AS DOUBLE) 
    END 																		AS discount_rate 	 	--账单折扣率
	,0					            											AS  actual_discount     --实际折扣率
	,NVL(t_pos.busi_table_num,0) 												AS 	busi_table_cou	 	--统计桌数
	,COALESCE(t_pos.customer_num,t_pos.person_num,0)	 		    			AS 	person_cou  		--就餐人数
	,NVL(t_list.small_powder_cou,0) 	    									AS 	small_powder_cou 	--小料数量
	,CAST(NVL(t_pos.bill_money,'0') AS DOUBLE)	 		    					AS 	bill_money	 		--账单金额
	,CAST(NVL(t_pos.bill_origin_money,'0') AS DOUBLE)	 	    				AS 	bill_origin_money	--账单原始金额
	,CAST(NVL(t_pos.account_money,'0') AS DOUBLE)	 	 	    				AS 	account_money	 	--账单应付款
	,CAST(NVL(t_pos.allowance_money,'0') AS DOUBLE)	 	    				    AS 	allowance_money	 	--折让金额
	,CAST(NVL(t_pos.coupon_money,'0') AS DOUBLE)		 	    				AS 	coupon_money	 	--现金券金额
	,CAST(NVL(t_pos.coupon_use,'0') AS DOUBLE)	 		    					AS 	coupon_use	 		--使用消费券金额
	,CAST(NVL(t_pos.discount_money,'0') AS DOUBLE)	 	    					AS 	discount_money	 	--折扣金额
	,CAST(NVL(t_pos.dish_money,'0') AS DOUBLE)	 		    					AS 	dish_money	 		--菜品金额
	,CAST(NVL(t_pos.free_charge_money,'0') AS DOUBLE)	 	    				AS 	free_charge_money	--免单金额
	,CAST(NVL(t_pos.gift_card_money,'0') AS DOUBLE)	 	    				    AS 	gift_card_money	 	--赠卡金额
	,CAST(NVL(t_pos.gift_dish_money,'0') AS DOUBLE)	 	    				    AS 	gift_dish_money	 	--赠菜金额
	,CAST(NVL(t_pos.ignore_money,'0') AS DOUBLE)	 		    				AS 	ignore_money	 	--抹零金额
	,CAST(NVL(t_pos.points_money,'0') AS DOUBLE)	 		    				AS 	points_money	 	--积分抵现金额
	,CAST(NVL(t_pos.reduce_money,'0') AS DOUBLE)	 		    				AS 	reduce_money		--优惠金额
	,CAST(NVL(t_pos.retreat_dish_money,'0') AS DOUBLE)	    					AS 	retreat_dish_money	--退菜金额
	,CAST(NVL(t_pos.service_charge,'0') AS DOUBLE)	 	    					AS 	service_charge	 	--服务费
	,CAST(NVL(t_list.goods_money,'0') AS DOUBLE) 			    				AS  goods_money		--销售商品收入
	--IF(免单金额>0, 账单原始金额 - 免单金额，账单原始金额 - 优惠金额) = 应收
	,CASE WHEN (NVL(t_pos.free_charge_money,'0')>'0')
			 THEN CAST(NVL(t_pos.bill_origin_money,'0') AS DOUBLE) - CAST(NVL(t_pos.free_charge_money,'0') AS DOUBLE )
		ELSE 
		  CAST(NVL(t_pos.bill_origin_money,'0') AS DOUBLE)- CAST(NVL(t_pos.reduce_money,'0') AS DOUBLE ) 
	 END  				 												AS receivable_money		 	--应收
	 --实际收入(账单应付款-赠卡金额-积分抵现金额-现金券金额)
	,CAST(NVL(t_pos.account_money,'0') AS DOUBLE ) 
    	-CAST(NVL(t_pos.gift_card_money,'0') AS DOUBLE )   
    	-CAST(NVL(t_pos.points_money,'0') AS DOUBLE )		
    	-CAST(NVL(t_pos.coupon_money,'0') AS DOUBLE )
        +CAST(NVL(t_pos.gift_dish_money,'0') AS DOUBLE) 		 			AS actual_bill_money	 	--实际收入
	,nvl(t_store.store_type,t_golbal_store.store_type) 												AS store_type				--门店类别（大陆、非大陆）
	,getdate()                                                          AS etl_time                 --数据写入时间
	,NULL																AS stu_discount_name		
	,NULL																AS stu_discount_money		
	,NULL																AS stu_coupon_discount		
	,NULL																AS opposite_account		
	,NULL																AS schedule_name
	,NULL																AS discount_reason	
	,t_pos.table_money  -- 桌台费用
	,t_pos.taxation_money -- 税金
	,CASE 
    	WHEN nvl(t_store.store_name,t_golbal_store.store_name) IN ("台湾二店","台湾三店","台湾六店","台湾七店","台湾八店","台湾九店","台湾十二店","台湾十四店","台湾十五店") AND t_pos.table_no >= 400 AND t_pos.table_no <= 450 THEN 1 
    	WHEN nvl(t_store.store_name,t_golbal_store.store_name) = "澳门一店" AND t_pos.table_no >= 1000 AND t_pos.table_no <= 1050 THEN 1
    	ELSE 0
    END 																AS is_take_out_table 		-- 港澳台是否外卖台(1:是,0:否)
    ,CASE 
		WHEN COALESCE(t.store_old_name,t_store.store_name,t_golbal_store.store_name) RLIKE '台湾|澳门|香港' THEN NVL(t_pos.contains_children,0)
		ELSE CASE 
				WHEN t_chil.table_bill_id IS NOT NULL THEN 1
				ELSE 0
			END
	END AS is_parenting -- 是否包含儿童(1是,0否)
	,t_misc.pay_miscellaneous	-- 杂项代付金额
	,IF(t_pos.student_money > 0,1,0) 									AS is_ustu_vip_discount		-- 是否包含大学生专享优惠菜品（1是0否）
	,student_money		-- 大学生专享菜品优惠金额
	,t_dish_reduce.promotion_money -- 动促优惠金额
	,t_dish_reduce.purchase_money -- 加购价优惠金额
	,t_dish_reduce.free_benefit_money -- 黑海权益优惠金额
	,t_pos.main_waiter_id			-- 专属客户经理编码
	,t_pos.main_waiter_name			-- 专属客户经理姓名
	,replace(t_pos.busi_date,'-','')									AS ds                       --分区
FROM udi.ods_pos_pro_table_bill_df t_pos --账单表
LEFT JOIN (
	SELECT 
        store_code,
        store_name,
        pos_store_id,
		max(store_nickname) 	as store_nickname,
		max(store_type)			as store_type,
		max(country_name)		as country_name
    FROM (
        SELECT  store_code
                ,store_name
                ,pos_store_id
				,store_nickname
				,store_type
				,country_name
        FROM cmdm.dim_pub_store_basic_simple 
        WHERE ds = to_char(DATEADD(getdate(), -1, 'dd'), 'yyyymmdd')
        UNION ALL 
        SELECT 
            map_t.store_old_code
            ,map_t.store_old_name
            ,basic_t.pos_store_id
            ,''		as store_nickname
            ,''		as store_type
            ,''		as country_name
        FROM udi.manual_feishu_jm_store_mapping map_t
        JOIN cmdm.dim_pub_store_basic_simple  basic_t
        ON map_t.store_old_code = basic_t.store_code
        AND basic_t.ds=TO_CHAR(DATEADD(TO_DATE(map_t.use_date,'yyyymmdd'),-1,'dd'),'yyyymmdd') 
    ) GROUP BY store_code,store_name,pos_store_id
) t_store ON t_pos.shop_id = t_store.pos_store_id
LEFT JOIN (
	SELECT  store_code
			,store_name
			,pos_store_id
			,store_type
			,country_name
	FROM cmdm.dim_pub_golbal_store_basic 
	WHERE ds = to_char(DATEADD(getdate(), -1, 'dd'), 'yyyymmdd')
) t_golbal_store ON t_pos.shop_id = t_golbal_store.pos_store_id
LEFT JOIN (
	SELECT 
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name,
		use_date,
		nvl(lose_date,'99999999') AS lose_date 
    FROM udi.manual_feishu_jm_store_mapping 
) t ON NVL(t_store.store_code,t_golbal_store.store_code) = t.store_new_code AND replace(t_pos.busi_date,'-','')>=t.use_date AND replace(t_pos.busi_date,'-','')<t.lose_date
  --结账服务员编码表
 LEFT JOIN udi.ods_pos_pro_employee_df t_emp_bill 
 ON t_pos.close_bill_waiter_id =t_emp_bill.id and t_emp_bill.ds='${bizdate}'
  --优惠服务员编码表
 LEFT JOIN udi.ods_pos_pro_employee_df t_emp_discount 
 ON t_pos.discount_waiter_id =t_emp_discount.id and t_emp_discount.ds='${bizdate}'
 --看台服务员编码表
 LEFT JOIN udi.ods_pos_pro_employee_df t_emp_waiter
 ON t_pos.waiter_id =t_emp_waiter.id and t_emp_waiter.ds='${bizdate}'
--是否是包间(第1段) 注意：如果回刷2023年4月份之前的数据，请注释掉第2、3段代码，使用第1段代码
--   LEFT JOIN cmdm.dim_pub_store_table  t_table
--  ON t_store.store_code  = t_table.store_code  AND t_pos.table_no	=  t_table.table_no
--   	AND t_table.ds= '${bizdate}'
--是否是包间(第2段)
 LEFT JOIN cmdm.dim_pub_store_table  t_table
 ON NVL(t_store.store_code,t_golbal_store.store_code)  = t_table.store_code  AND t_pos.table_id	=  t_table.table_id
  	AND t_table.ds= '${bizdate}'
--是否是包间(第3段)
LEFT JOIN (
    SELECT store_code,table_no,is_area_room,table_type
    FROM (
        SELECT
            store_code,table_no,ts,table_enable_bi,dr,table_name,is_area_room,table_type,
            row_number() OVER (PARTITION BY store_code, table_no 
                                ORDER BY CASE 
                                            WHEN dr = 'N' THEN 1
                                            ELSE 0 END DESC 
                                        , CASE  
                                            WHEN table_enable_bi = 'Y' THEN 1 
                                            ELSE 0 END DESC
                                        ,ts DESC
                                ) AS rn
        FROM cmdm.dim_pub_store_table
        WHERE ds = '${bizdate}'
        )
    WHERE rn = 1
    ) t_table2
ON COALESCE(t.store_old_code,t_store.store_code,t_golbal_store.store_code) = t_table2.store_code AND t_pos.table_no = t_table2.table_no

	 --是否免单、打折
LEFT JOIN
		(	
			SELECT 
				table_bill_id
				,MAX(CASE WHEN abnormal_code = 'abnormal_2' THEN 1 ELSE 0 END) AS is_free_charge 	--是否免单
				,MAX(CASE WHEN abnormal_code = 'abnormal_1' THEN 1 ELSE 0 END) AS is_discount 		--是否打折
			FROM udi.ods_pos_bill_abnormal_log_df  --账单异常
			WHERE ds='${bizdate}' and dr = 'N'
			GROUP BY table_bill_id
		)t_abnormal
 ON t_pos.id =t_abnormal.table_bill_id 

	--是否奉送
LEFT JOIN
		(	
			SELECT table_bill_id,1 AS is_give --是否奉送
			FROM udi.ods_pcm_pro_dish_action_df  --菜品活动表
			WHERE ds='${bizdate}'and  reason = 'gift' and dr = 'N'
			GROUP BY table_bill_id 
		)t_give
ON t_pos.id =t_give.table_bill_id 

	--礼券消费流水表	
LEFT JOIN (
		SELECT  1 AS is_coupon --是否大学生优惠支付(1是 0否)
				,table_bill_id
				,MAX(if(name rlike '69折|6.9折' ,'69.0',if(name  like '%8.8%','88.0',null) ))  coupon_discount --折扣率
		FROM udi.ods_pos_pro_coupon_log_df 
		WHERE ds = MAX_PT ('udi.ods_pos_pro_coupon_log_df')
			AND dr = 'N'
			AND (upper(batch_no) = 'YHYY' OR (name RLIKE '69折|6.9折|8.8折' AND small_type IN ('ALIPAY_BIZ_VOUCHER','ALIPAY_DISCOUNT_VOUCHER')) OR MEMO IN ('3', '4'))
			-- AND (upper(batch_no) = 'YHYY' OR name RLIKE '69折|6.9折|8.8' OR MEMO IN ('3', '4'))
		GROUP BY table_bill_id
	) t_coupon 
ON t_pos.id = t_coupon.table_bill_id

	--手动打大学生支付宝优惠账单的特殊处理门店表--珠海一店
LEFT JOIN (
	SELECT '1' AS is_special,pos_store_id,store_code,store_name,start_dt,end_dt
	FROM udi.manual_alipay_bill_special_stores 
	WHERE is_ava='1'
	AND '${bizdate}' BETWEEN start_dt AND end_dt
	) t_special_stores
ON t_pos.shop_id = t_special_stores.pos_store_id

	--折扣记录表
LEFT JOIN
(	
			SELECT  
				 t_charge.table_bill_id 	--桌台账单ID
				,t_charge.source_type  		--折扣来源,1:服务全单折扣,2:服务员方案折扣，3:券折扣,4:方案折扣
				--t_charge.reason打折原因调整为 "员工用餐",去掉 "员工餐"和"员工代金券"  20220210
				,t_charge.reason			--打折原因
				,(CASE WHEN t_charge.reason in('员工餐','员工用餐','员工代金券','员工用餐（不积分）','员工用餐（无核验码，不积分）') THEN 1 ELSE 0 END) AS is_emp --是否员工餐1是0否
				,CASE WHEN t_charge.source_type = '1' 
							THEN cast(t_charge.discount_rate as STRING) 
					  ELSE cast(t_scheme_b.discount_rate as STRING)
				  END	AS discount_rate	--折扣比例
			FROM 
				(
					SELECT table_bill_id, source_type, discount_rate, discount_source_id, reason
							, row_number() OVER (PARTITION BY table_bill_id, shop_id ORDER BY ts DESC) AS rn
					FROM udi.ods_pos_pro_discount_charge_df  --折扣记录表
					WHERE ds ='${bizdate}' AND dr = 'N'
				) t_charge

			LEFT JOIN udi.ods_pos_pro_discount_scheme_df t_scheme --折扣编码子表
			ON t_charge.discount_source_id=t_scheme.id and t_scheme.dr='N' and t_scheme.ds= '${bizdate}'

			LEFT JOIN 
				(
					SELECT distinct discount_scheme_id, discount_rate 
					 FROM udi.ods_pos_pro_discount_scheme_b_df
					 WHERE  dr='N' and ds= '${bizdate}'
					 AND CAST(discount_rate AS BIGINT) != 100
				 ) t_scheme_b   --折扣编码主表
			ON t_scheme.id=t_scheme_b.discount_scheme_id
			WHERE t_charge.rn = 1 

	) t_discount  --折扣率
ON t_pos.id=t_discount.table_bill_id

--点餐表 统计商品总金额  区分菜品商品
 LEFT JOIN 
 (
	SELECT  t_dish.table_bill_id
			----(数量*单价)-折扣金额-平均账单折扣金额-自动抹零分摊金额-赠卡金额
			,SUM(CASE 
					WHEN t_pcm_dish.consumption_rate = '13' THEN 
							nvl(t_dish.quantity,0) 
							* nvl(t_dish.dish_price,0) 
							- nvl(t_dish.dish_discount_money,0) 
							- nvl(t_dish.avg_bill_discount_money,0) 
							- nvl(t_dish.ignore_money,0) 
							- nvl(t_dish.gift_card_money,0)
					ELSE 0 
				END
				)                                                                               AS goods_money --商品总金额
			,SUM(CASE 
					WHEN t_dish.dish_relate_id = 'C2705950040000008E00000000357007' THEN CAST(NVL(quantity,0) AS BIGINT) 
					ELSE 0 END
				)                                                                         		 AS small_powder_cou --小料数量
	FROM(
			SELECT  lis.dish_id --菜品id
					,lis.dish_name --菜品名称
					,lis.table_bill_id --菜单编号
					,lis.dish_price --菜品单价
					,lis.quantity --数量
					,lis.dish_discount_money
					,lis.avg_bill_discount_money
					,lis.ignore_money --自动抹零分摊金额
					,lis.gift_card_money --赠卡金额
					,bill.busi_date as busi_date--业务日期
					,lis.dish_relate_id -- 菜品关联ID
					,lis.dr
			FROM udi.ods_pos_pro_dish_list_detail_df  lis--菜单明细表
			INNER JOIN (
					SELECT  id
							,REPLACE(busi_date,'-','') AS busi_date
					FROM    udi.ods_pos_pro_table_bill_df
					WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') 
					AND     SUBSTR(REPLACE(busi_date,'-',''), 1, 6) = substr('${bizdate}',1,6)

				) bill
			ON lis.table_bill_id=bill.id
			-- WHERE ds='${bizdate}'
			WHERE lis.ds= TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') -- 获取最新分区数据
			AND lis.dr = 'N'
			AND (
					lis.dish_abnormal_status is null 
					or lis.dish_abnormal_status ='' 
					or lis.dish_abnormal_status = 'discount' 
					or COALESCE(LOWER(lis.dish_abnormal_status), '-9999') NOT IN ('gift', 'retreat', 'freecharge')
					) --菜品异常状态
		) t_dish
		LEFT OUTER JOIN(
			SELECT  id
					,consumption_rate --消费税率
					,ds
			FROM udi.ods_pcm_pro_dish_df --菜品表
			WHERE substr(ds,1,6)=substr('${bizdate}',1,6) 
		) t_pcm_dish
		ON t_dish.dish_id = t_pcm_dish.id
		and t_dish.busi_date=t_pcm_dish.ds
	--AND t_pcm_dish.is_delete = 'N'
	GROUP BY  t_dish.table_bill_id
 )t_list
ON t_pos.id = t_list.table_bill_id
LEFT JOIN(	
	SELECT  1 AS is_coupon -- 是否大学生优惠
		,t_charge.table_bill_id 	--桌台账单ID
		,t_charge.source_type  		--折扣来源,1:服务全单折扣,2:服务员方案折扣，3:券折扣,4:方案折扣
		--t_charge.reason打折原因调整为 "员工用餐",去掉 "员工餐"和"员工代金券"  20220210
		,t_charge.reason			--打折原因
		,CASE WHEN t_charge.source_type = '1' 
					THEN cast(t_charge.discount_rate as STRING) 
			  ELSE cast(t_scheme_b.discount_rate as STRING)
		  END	AS discount_rate	--折扣比例
	FROM(
			SELECT table_bill_id, source_type, discount_rate, discount_source_id, reason
					, row_number() OVER (PARTITION BY table_bill_id, shop_id ORDER BY ts DESC) AS rn
			FROM udi.ods_pos_pro_discount_charge_df  --折扣记录表
			WHERE ds ='${bizdate}' AND dr = 'N' AND reason = '大学生折扣'
		) t_charge
		LEFT JOIN udi.ods_pos_pro_discount_scheme_df t_scheme --折扣编码子表
		ON t_charge.discount_source_id=t_scheme.id and t_scheme.dr='N' and t_scheme.ds= '${bizdate}'
		LEFT JOIN (
			SELECT distinct discount_scheme_id, discount_rate 
			 FROM udi.ods_pos_pro_discount_scheme_b_df
			 WHERE  dr='N' and ds= '${bizdate}'
			 AND CAST(discount_rate AS BIGINT) != 100
		 ) t_scheme_b   --折扣编码主表
	ON t_scheme.id=t_scheme_b.discount_scheme_id
	WHERE t_charge.rn = 1 
)ustu_discount  --手动大学生折扣率
ON t_pos.id=ustu_discount.table_bill_id
LEFT JOIN(
	SELECT	t_charge.table_bill_id 	--桌台账单ID
                ,t_charge.source_type   --折扣来源,1:服务全单折扣,2:服务员方案折扣，3:券折扣,4:方案折扣
                ,t_charge.reason        --打折原因
                ,CASE 
                    WHEN t_scheme_b.discount_rate = 69 THEN 1
                    ELSE 0
                END AS is_coupon -- 是否大学生支付宝
                ,CAST(t_scheme_b.discount_rate AS STRING) AS discount_rate	--折扣比例
        FROM(
                SELECT table_bill_id, source_type, discount_rate, discount_source_id, reason
                        , row_number() OVER (PARTITION BY table_bill_id, shop_id ORDER BY ts DESC) AS rn
                FROM udi.ods_pos_pro_discount_charge_df  --折扣记录表
                WHERE ds ='${bizdate}' AND dr = 'N'
            ) t_charge
            LEFT JOIN udi.ods_pos_pro_discount_scheme_df t_scheme --折扣编码子表
            ON t_charge.discount_source_id=t_scheme.id AND t_scheme.dr='N' AND t_scheme.ds= '${bizdate}'
            LEFT JOIN (
                SELECT DISTINCT discount_scheme_id, discount_rate 
                FROM udi.ods_pos_pro_discount_scheme_b_df
                WHERE  dr='N' AND ds= '${bizdate}'
                AND CAST(discount_rate AS BIGINT) != 100
            ) t_scheme_b   --折扣编码主表
        ON t_scheme.id=t_scheme_b.discount_scheme_id
        WHERE t_charge.rn = 1 AND t_charge.reason RLIKE '大学生'
)hmt_coupon
ON t_pos.id=hmt_coupon.table_bill_id
LEFT JOIN (
	SELECT table_bill_id
	FROM (
		SELECT	table_bill_id
				,ROW_NUMBER() OVER(PARTITION BY table_bill_id ORDER BY ts desc) rn
		FROM udi.ods_pos_pro_bill_member_label_df
		WHERE ds = MAX_PT('udi.ods_pos_pro_bill_member_label_df') AND label_group = 'children_dish' AND label_name = '是' AND label_value = '1'
		AND dr = 'N'
	)
)t_chil
ON t_pos.id = t_chil.table_bill_id
LEFT JOIN (
	SELECT 
		table_bill_id,SUM(CAST(pay_amout AS DOUBLE)) AS pay_miscellaneous	-- 杂项代付金额
	FROM udi.ods_pos_pro_miscellaneous_pay_df 
	WHERE ds = '${bizdate}'
	AND dr = 'N'
	GROUP BY table_bill_id
)t_misc
ON t_pos.id = t_misc.table_bill_id
LEFT JOIN (
	SELECT	table_bill_id
			,SUM(IF(reduce_type = 'promotion',CAST(total_reduce_amount AS DOUBLE),0)) AS promotion_money -- 动促优惠金额
			,SUM(IF(reduce_type = 'purchase',CAST(total_reduce_amount AS DOUBLE),0)) AS  purchase_money -- 加价购优惠金额
			,SUM(IF(reduce_type = 'freeBenefit',CAST(total_reduce_amount AS DOUBLE),0)) AS free_benefit_money -- 黑海权益优惠金额
	FROM udi.ods_pos_pro_table_reduce_dish_detail_df
	WHERE ds = MAX_PT('udi.ods_pos_pro_table_reduce_dish_detail_df')
	AND dr = 'N'
	GROUP BY table_bill_id
)t_dish_reduce
ON t_pos.id = t_dish_reduce.table_bill_id
WHERE ( t_pos.is_aa IS NULL OR  t_pos.is_aa = '' 
		        OR ( t_pos.is_aa = 'Y' AND  t_pos.parent_id IS NULL)
		        OR ( t_pos.is_aa = 'Y' 	AND  t_pos.parent_id = '')
		      ) -- 对并台和AA账单进行兼容 
	AND t_pos.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') -- 获取最新分区数据
	AND t_pos.dr='N' 
	AND LENGTH(t_pos.busi_date) >0
	AND substr(REPLACE(t_pos.busi_date,'-',''),1,8) >=substr('${bizdate}',1,6)||'01'  --获取当月账单数据
	AND substr(REPLACE(t_pos.busi_date,'-',''),1,8) <='${bizdate}'
    AND t_pos.shop_id IN ('CA431F23E40000008000000000140032','415A8DF0E3E10E8F000163E06628F042'
		,'C13352A7D4000000A60000000016E000','E0CD81CA400000008C00000000140023')
;






--SELECT *
--FROM cmdm.dim_pub_store_basic 
--where ds = '${bizdate}'
--  AND store_name IN ('郑州新一店','郑州二十四店','郑州三十四店','郑州十八店')
