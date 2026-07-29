--odps sql 
--********************************************************************--
--创建时间:2023-07-11 15:52:01
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（POS预占和退菜、出库数据不一致告警(创建时间<48小时)统计数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--门店名称 异常菜品数量 账单内菜品总数 异常菜品千分比(异常菜品占近48小时内菜品比例)
WITH tb AS (SELECT b.store_name AS storename
                  ,a.order_id AS orderid
                  ,COUNT(1) AS dish_count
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
    AND a.dish_code NOT IN ('14010105', '12010006', '12020050', '12020042', '12010001')
--ORDER BY orderid, ordertime ASC
GROUP BY b.store_name,a.order_id)
,tb2 AS (SELECT storename
               ,orderid
               ,COUNT(1) AS dish_alarm
           FROM alg_prd.ads_scm_monitor_pos_order_occupied_df
          WHERE ds = '${bizdate}'
          AND type = '3'
          GROUP BY storename,orderid)
INSERT OVERWRITE TABLE alg_prd.ads_scm_bk_scm_exception_report_di PARTITION (ds=${bizdate})
SELECT tb2.storename AS shop_name
      ,SUM(tb2.dish_alarm) AS number_abnormal_dishes
      ,SUM(tb.dish_count) AS total_number_dishes_bill
      ,MAX(st.dish_count) AS dish_count
      ,ROUND(SUM(tb2.dish_alarm)/MAX(st.dish_count)*100,2) AS percentage_abnormal_dishes
FROM tb2
LEFT JOIN tb
       ON tb2.storename = tb.storename
      AND tb2.orderid = tb.orderid
LEFT JOIN (SELECT storename,SUM(tb.dish_count) AS dish_count
           FROM tb
           GROUP BY storename) AS st
       ON tb2.storename = st.storename
GROUP BY tb2.storename
;
