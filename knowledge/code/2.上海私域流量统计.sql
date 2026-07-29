--odps sql 
--********************************************************************--
--创建时间:2023-07-05 09:59:20
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  main.ds -- 日期
        ,SUBSTR(main.store_name,1,2) AS city_name -- 门店名称
        ,COUNT(DISTINCT main.mbr_id) AS mbr_nums -- 消费会员数
        ,COUNT(DISTINCT main.pos_id) AS bill_nums -- 消费订单数
        ,SUM(main.actual_bill_money) AS bill_money -- 消费实收金额
        ,SUM(main.receivable_money) AS receivable_money -- 消费应收金额
        ,COUNT(DISTINCT CASE WHEN bill.mbr_id IS NULL THEN main.mbr_id ELSE NULL END) AS new_mbr_num -- 新消费会员数
        ,COUNT(DISTINCT CASE WHEN bill.mbr_id IS NOT NULL THEN main.mbr_id ELSE NULL END) AS old_mbr_num -- 老消费会员数
        ,COUNT(DISTINCT CASE WHEN bill.mbr_id IS NULL THEN main.pos_id ELSE NULL END) AS new_bill_num -- 新消费订单数
        ,COUNT(DISTINCT CASE WHEN bill.mbr_id IS NOT NULL THEN main.pos_id ELSE NULL END) AS old_bill_num -- 老消费订单数
        ,SUM(CASE WHEN bill.mbr_id IS NULL THEN main.actual_bill_money ELSE NULL END) AS new_bill_money -- 新消费实收金额
        ,SUM(CASE WHEN bill.mbr_id IS NOT NULL THEN main.actual_bill_money ELSE NULL END) AS old_bill_money -- 老消费实收金额
        ,SUM(CASE WHEN bill.mbr_id IS NULL THEN main.receivable_money ELSE NULL END) AS new_receivable_money -- 新消费应收金额
        ,SUM(CASE WHEN bill.mbr_id IS NOT NULL THEN main.receivable_money ELSE NULL END) AS old_receivable_money -- 老消费应收金额
        -- 增加私域部分的统计
        ,COUNT(DISTINCT CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NOT NULL) THEN main.mbr_id ELSE NULL END) AS old_grp_num -- 消费老客中私域用户数
        ,COUNT(DISTINCT CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NOT NULL) THEN main.pos_id ELSE NULL END) AS old_grp_bill_num -- 消费老客订单中私域用户订单数
        ,SUM(CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NOT NULL) THEN main.actual_bill_money ELSE NULL END) AS old_grp_bill_money -- 消费老客应收金额中私域用户实收金额数
        ,SUM(CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NULL) THEN main.actual_bill_money ELSE NULL END) AS old_no_grp_bill_money -- 消费老客应收金额中私域用户实收金额数
        ,COUNT(DISTINCT CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NULL) THEN main.mbr_id ELSE NULL END) AS old_no_grp_num -- 消费老客中非私域用户数
        ,COUNT(DISTINCT CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NULL) THEN main.pos_id ELSE NULL END) AS old_no_grp_bill_num -- 消费老客中非私域用户订单数
        ,SUM(CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NOT NULL) THEN main.receivable_money ELSE NULL END) AS old_grp_receivable_money -- 消费老客应收金额中私域用户应收金额数
        ,SUM(CASE WHEN (bill.mbr_id IS NOT NULL AND grp.mbr_id IS NULL) THEN main.receivable_money ELSE NULL END) AS old_no_grp_receivable_money -- 消费老客应收金额中私域用户应收金额数
FROM    (
            SELECT  mbr_id
                    ,pos_id
                    ,actual_bill_money
                    ,ds
                    ,receivable_money
                    ,store_name
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) = '${month}'
            AND     mbr_id IS NOT NULL
            AND     (
                        is_empl_dining = 0
                        OR      discount_rate > 80
            )
            AND     pay_status = '2'
            AND     store_name LIKE '上海%'
        ) main
LEFT OUTER JOIN (
                    SELECT  mbr_id
                    FROM    edw_prd.dws_mbr_store_bill_mi
                    WHERE   MS < '${month}'
                    GROUP BY mbr_id
                ) bill
ON      main.mbr_id = bill.mbr_id
LEFT OUTER JOIN (
                    SELECT  DISTINCT member_id AS mbr_id
                    FROM    alg_prd.ads_qiwei_group_relation_df
                    WHERE   ds = REGEXP_REPLACE(SUBSTR(DATE_SUB(FROM_UNIXTIME(UNIX_TIMESTAMP()),1),1,10),'-','')
                    UNION
                    SELECT  DISTINCT member_id AS mbr_id
                    FROM    alg_prd.ads_qiwei_account_relation_df
                    WHERE   ds = REGEXP_REPLACE(SUBSTR(DATE_SUB(FROM_UNIXTIME(UNIX_TIMESTAMP()),1),1,10),'-','')
                ) grp
ON      main.mbr_id = grp.mbr_id
GROUP BY main.ds
         ,SUBSTR(main.store_name,1,2)
ORDER BY main.ds
;
