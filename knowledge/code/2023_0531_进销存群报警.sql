
--POS预占和退菜、出库数据不一致告警(创建时间<48小时) 【数据总条数：220;图片显示10条】

SELECT 
    b.store_name AS storename,
    a.dish_name AS dishname,
    a.dish_code AS dishcode,
    a.order_id AS orderid,
    a.bill_no AS billno,
    a.order_uni_code AS unicode,
    CASE 
        WHEN bill_dish_type = '1' THEN '菜品'
        WHEN bill_dish_type = '2' THEN '锅底'
        WHEN bill_dish_type = '3' THEN '锅底底料'
        WHEN bill_dish_type = '4' THEN '套餐'
        ELSE ''
    END AS billdishtype,
    a.pre_occupied_date AS ordertime
FROM
    udi.ods_chain_scm_pos_order_occupied_df a
    LEFT JOIN udi.ods_supply_td_shop_df b ON a.shop_id = b.shop_id AND b.ds = '${bizdate}'
    LEFT JOIN (
        SELECT 
            bill_no,
            pay_status,
            shop_id
        FROM
            udi.ods_pos_pro_table_bill_df
        WHERE 
            FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT )) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -36, 'HH') AS DATETIME)
          AND ds = '${bizdate}'
        GROUP BY 
            bill_no,pay_status,shop_id
    ) bill ON bill.bill_no = a.bill_no AND a.shop_id = bill.shop_id
WHERE 
    a.channel = 'POS' 
    AND bill.pay_status = '2'
    AND a.ds = '${bizdate}'
    AND CAST(a.create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -36, 'HH') AS DATETIME)
    AND CAST(a.create_time AS DATETIME) < CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -12, 'HH') AS DATETIME)
    AND a.order_uni_code NOT IN (
                                SELECT DISTINCT 
                                    order_uni_code 
                                FROM 
                                    udi.ods_chain_scm_pos_order_release_df
                                WHERE 
                                    CAST(create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -38, 'HH') AS DATETIME)
                                AND ds = '${bizdate}'
    )
    AND a.order_uni_code NOT IN (
                                SELECT DISTINCT 
                                    order_uni_code 
                                FROM 
                                    udi.ods_chain_scm_pos_order_consume_df
                                WHERE 
                                    channel = 'POS' 
                                    AND ds = '${bizdate}'
                                    AND CAST(create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -38, 'HH') AS DATETIME)
    )
    AND a.dish_code NOT IN ('14010105', '12010006', '12020050', '12020042', '12010001')
ORDER BY orderid, ordertime ASC;













-----------------------
SELECT
	b.store_name AS storename,
	a.dish_name AS dishname,
	a.dish_code AS dishcode,
	a.order_id AS orderid,
	a.bill_no AS billno,
	CASE
		WHEN a.bill_dish_type = '1' THEN '菜品' 
		WHEN a.bill_dish_type = '2' THEN '锅底' 
		WHEN a.bill_dish_type = '3' THEN '锅底底料' 
		WHEN a.bill_dish_type = '4' THEN '套餐' 
		ELSE ''
	END AS billdishtype,
	a.pre_occupied_date AS ordertime 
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
ORDER BY
	orderid,
	ordertime ASC;


    SELECT SUBSTR(GETDATE(),1,10)