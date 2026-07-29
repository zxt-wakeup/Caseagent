--odps sql 
--********************************************************************--
--创建时间:2022-11-28 14:14:23
--创建者:孙文润 
--功能说明：模型缓冲层-交易域-支付账单事实表模型表  
--加工逻辑：支付账单事实表模型表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

         store_code
        ,busi_date
        ,time_region
        ,actual_bill_money
        ,goods_money
        ,busi_table_cou
        ,pay_status


set odps.sql.type.system.odps2 = true;
--INSERT OVERWRITE TABLE   PARTITION (ds)
SELECT DISTINCT 
	t_store.store_code	 		 									AS 	store_code			--店铺编码
	,TO_DATE(busi_date, 'yyyy-mm-dd')						 		AS  busi_date   		--营业日期
	,CASE 
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '08:00' AND '13:59' THEN '08:00-13:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '14:00' AND '16:59' THEN '14:00-16:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') BETWEEN '17:00' AND '21:59' THEN '17:00-21:59'
		WHEN TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') > '21:59' 
					OR TO_CHAR(FROM_UNIXTIME(CAST(t_pos.open_time / 1000 AS BIGINT)), 'HH:mi') < '08:00'
				THEN '22:00-(次)07:59' 
	  END 																		AS 	time_region			--开台时间四个时段
	,CAST(NVL(t_pos.account_money,'0') AS DOUBLE ) 
    	-CAST(NVL(t_pos.gift_card_money,'0') AS DOUBLE )   
    	-CAST(NVL(t_pos.points_money,'0') AS DOUBLE )		
    	-CAST(NVL(t_pos.coupon_money,'0') AS DOUBLE ) 		 			AS actual_bill_money	 	--实际收入
	,CAST(NVL(t_list.goods_money,'0') AS DOUBLE) 			    				AS  goods_money		--销售商品收入
	,NVL(t_pos.busi_table_num,0) 												AS 	busi_table_cou	 	--统计桌数
	,t_pos.pay_status			   									AS 	pay_status	 		--账单支付状态	
	,replace(t_pos.busi_date,'-','')									AS ds                       --分区
FROM udi.ods_pos_pro_table_bill_df t_pos --账单表
	--POS门店表
LEFT JOIN 
	(SELECT store_code,store_name,store_nickname,pos_store_id,store_type
			FROM cmdm.dim_pub_store_basic_simple  
			WHERE ds='${bizdate}'
	) t_store 
ON t_pos.shop_id=t_store.pos_store_id 


--点餐表 统计商品总金额  区分菜品商品
 LEFT JOIN 
 (
	SELECT  t_dish.table_bill_id
				----(数量*单价)-折扣金额-平均账单折扣金额-自动抹零分摊金额-赠卡金额
			,SUM(
					nvl(t_dish.quantity,0) 
					* nvl(t_dish.dish_price,0) 
					- nvl(t_dish.dish_discount_money,0) 
					- nvl(t_dish.avg_bill_discount_money,0) 
					- nvl(t_dish.ignore_money,0) 
					- nvl(t_dish.gift_card_money,0)
					)                                                                               AS goods_money --商品总金额
			,SUM(
					CASE 
						WHEN dish_name like '自选小料%' THEN CAST(NVL(quantity,0) AS BIGINT) 
						ELSE 0 END
				)                                                                         		 AS small_powder_cou --小料数量
	FROM
	(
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
	LEFT OUTER JOIN
	(
		SELECT  id
				,consumption_rate --消费税率
				,ds
		FROM udi.ods_pcm_pro_dish_df --菜品表
		WHERE substr(ds,1,6)=substr('${bizdate}',1,6) 
	) t_pcm_dish
	ON t_dish.dish_id = t_pcm_dish.id
	and t_dish.busi_date=t_pcm_dish.ds
	WHERE t_pcm_dish.consumption_rate = '13'
	--AND t_pcm_dish.is_delete = 'N'
	GROUP BY  t_dish.table_bill_id
 )t_list
ON t_pos.id = t_list.table_bill_id

 WHERE ( t_pos.is_aa IS NULL OR  t_pos.is_aa = '' 
		        OR ( t_pos.is_aa = 'Y' AND  t_pos.parent_id IS NULL)
		        OR ( t_pos.is_aa = 'Y' 	AND  t_pos.parent_id = '')
		      ) -- 对并台和AA账单进行兼容 
	AND t_pos.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') -- 获取最新分区数据
	AND t_pos.dr='N' 
	AND LENGTH(t_pos.busi_date) >0
	AND substr(REPLACE(t_pos.busi_date,'-',''),1,8) >=substr('${bizdate}',1,6)||'01'  --获取当月账单数据
	AND substr(REPLACE(t_pos.busi_date,'-',''),1,8) <='${bizdate}'
;