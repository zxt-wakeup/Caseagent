--odps sql 
--********************************************************************--
--创建时间:2023-06-01 15:52:02
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（POS结账后预占未释放告警）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----------------------
INSERT OVERWRITE TABLE alg_prd.ads_scm_monitor_pos_order_checkout_df PARTITION (ds=${bizdate})
SELECT UUID(),
	b.store_name AS storename,
	a.dish_name AS dishname,
	a.dish_code AS dishcode,
	a.order_id AS orderid,
	a.bill_no AS billno,
	a.order_uni_code AS unicode,
	CASE
		WHEN a.bill_dish_type = '1' THEN '菜品' 
		WHEN a.bill_dish_type = '2' THEN '锅底' 
		WHEN a.bill_dish_type = '3' THEN '锅底底料' 
		WHEN a.bill_dish_type = '4' THEN '套餐' 
		ELSE ''
	END AS billdishtype,
	a.pre_occupied_date AS ordertime,
    GETDATE()
FROM
	udi.ods_chain_scm_pos_order_occupied_df a 
	LEFT JOIN udi.ods_supply_td_shop_df  b ON a.shop_id = b.shop_id AND b.ds = '${bizdate}'
WHERE
	a.order_id IN (
		SELECT DISTINCT order_id 
		FROM udi.ods_chain_scm_pos_order_consume_df
		WHERE create_time > concat( SUBSTR(GETDATE(),1,10), ' 00:00:00' ) 
        AND ds = '${bizdate}'
		AND create_time < DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -1, 'HH')
		AND channel = 'POS'
	) 
	AND a.order_uni_code NOT IN ( 
		SELECT DISTINCT order_uni_code 
		FROM udi.ods_chain_scm_pos_order_release_df
        WHERE ds = '${bizdate}'
	) 
	AND a.order_uni_code NOT IN ( 
		SELECT DISTINCT order_uni_code 
		FROM udi.ods_chain_scm_pos_order_consume_df
        WHERE ds = '${bizdate}'
	) 
	AND a.dish_code NOT IN ( '14010105', '12010006', '12020050', '12020042', '12010001' ) 
  AND a.ds = '${bizdate}'
--ORDER BY orderid, ordertime ASC
;