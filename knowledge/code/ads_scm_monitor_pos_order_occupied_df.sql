--odps sql 
--********************************************************************--
--创建时间:2023-06-01 15:52:43
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（例如：OS预占和退菜、出库数据不一致告警）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--POS预占和退菜、出库数据不一致告警(创建时间<48小时) 【数据总条数：220;图片显示10条】

INSERT OVERWRITE TABLE alg_prd.ads_scm_monitor_pos_order_occupied_df PARTITION (ds=${bizdate},type = '3')
SELECT UUID(),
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
    a.pre_occupied_date AS ordertime,
    GETDATE(),
    IF(bill.pay_status = '2','Y','N') AS bill_status --新增字段
FROM
    udi.ods_chain_scm_pos_order_occupied_df a --预占库存MQ
    LEFT JOIN udi.ods_supply_td_shop_df b ON a.shop_id = b.shop_id AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
    LEFT JOIN (
        SELECT 
            bill_no,
            pay_status,
            shop_id
        FROM
            alg_prd.ods_pro_table_bill_df --桌台账单表
        WHERE 
            FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT )) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -96, 'HH') AS DATETIME)
          AND ds = '${bizdate}'
        GROUP BY 
            bill_no,pay_status,shop_id
    ) bill ON bill.bill_no = a.bill_no AND a.shop_id = bill.shop_id
WHERE 
    a.channel = 'POS' 
    AND bill.pay_status = '2'
    AND a.ds = '${bizdate}'
    AND CAST(a.create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -96, 'HH') AS DATETIME)
    AND CAST(a.create_time AS DATETIME) < CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -72, 'HH') AS DATETIME)
    AND a.order_uni_code NOT IN (SELECT DISTINCT order_uni_code 
                                FROM udi.ods_chain_scm_pos_order_release_df --释放库存MQ
                                WHERE ds = '${bizdate}'
                                --AND CAST(create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -38, 'HH') AS DATETIME)
                                
    )
    AND a.order_uni_code NOT IN (SELECT DISTINCT order_uni_code 
                                FROM udi.ods_chain_scm_pos_order_consume_df --消耗库存MQ
                                WHERE channel = 'POS' 
                                    AND ds = '${bizdate}'
                                    --AND CAST(create_time AS DATETIME) > CAST(DATEADD(FROM_UNIXTIME(UNIX_TIMESTAMP()), -38, 'HH') AS DATETIME)
    )
    AND a.dish_code NOT IN ('14010105', '12010006', '12020050', '12020042', '12010001')
--ORDER BY orderid, ordertime ASC
;


--SELECT
--    b.store_name as storename,
--		a.dish_name as dishname,
--		a.dish_code as dishcode,
--		a.order_id as orderid,
--		a.bill_no as billno,
--		a.order_uni_code as unicode,
--		CASE WHEN bill_dish_type = '1' THEN '菜品'
--     WHEN bill_dish_type = '2' THEN '锅底'
--     WHEN bill_dish_type = '3' THEN '锅底底料'
--     WHEN bill_dish_type = '4' THEN '套餐' ELSE '' 
--		 END as billdishtype,
--		a.pre_occupied_date as ordertime
--		FROM
--			`scm_pos_order_occupied` AS a
--			LEFT JOIN td_shop AS b ON a.shop_id = b.shop_id 
--			left join (select bill_no,pay_status,shop_id from pro_table_bill where create_time> unix_timestamp(DATE_SUB( NOW(), INTERVAL 36 HOUR )) GROUP BY bill_no,pay_status,shop_id) as bill on bill.bill_no=a.bill_no and a.shop_id=bill.shop_id
--		WHERE
--			a.channel = "POS" 
--			and bill.pay_status="2"
--			AND a.create_time >  DATE_FORMAT( DATE_SUB( NOW(), INTERVAL 36 HOUR ), '%Y-%m-%d %H:%i:%S' ) 
--			AND a.create_time <  DATE_FORMAT( DATE_SUB( NOW(), INTERVAL 12 HOUR ), '%Y-%m-%d %H:%i:%S' ) 
--			AND a.order_uni_code NOT IN ( SELECT DISTINCT order_uni_code FROM scm_pos_order_release WHERE  create_time > DATE_FORMAT( DATE_SUB( NOW(), INTERVAL 38 HOUR ), '%Y-%m-%d %H:%i:%S' ) )
--			AND a.order_uni_code NOT IN ( SELECT DISTINCT order_uni_code FROM scm_pos_order_consume WHERE channel = "POS" AND create_time > DATE_FORMAT( DATE_SUB( NOW(), INTERVAL 38 HOUR ), '%Y-%m-%d %H:%i:%S' )  )
--			AND a.dish_code NOT IN ( "14010105", "12010006", "12020050", "12020042", "12010001" ) 
--		order by orderid,ordertime asc