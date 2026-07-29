--- df_last_expense_time 可以做优化 按照业务日期来看上次消费的时间
SET odps.sql.hive.compatible = true
;

WITH last_expense_time AS 
(
    SELECT  mbr_id
            ,MAX(bill_time) AS last_expense_time
            ,MONTH(MAX(bill_time)) AS last_m
            ,QUARTER(MAX(bill_time)) AS last_q
            ,DAYOFWEEK(MAX(bill_time)) AS last_dw
            ,WEEKDAY(MAX(bill_time)) AS last_wk
            ,DATEDIFF(FROM_UNIXTIME(UNIX_TIMESTAMP('${today}','yyyyMMdd')),FROM_UNIXTIME(UNIX_TIMESTAMP(MAX(bill_time),'yyyy-MM-dd HH:mm:ss'))) AS df_last_expense_time
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                        ,a.bill_time
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
)
--
,table1 AS 
(
    SELECT  mbr_id
            ,store_name
            ,store_code
            ,COUNT(1) AS expense_times
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
             ,store_code
             ,store_name
)
,table2 AS 
(
    SELECT  mbr_id
            ,MAX(bill_time) AS last_expense_time
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                        ,a.bill_time
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
)
,RankedExpenses AS 
(
    SELECT  mbr_id
            ,store_name
            ,store_code
            ,expense_times
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY expense_times DESC ) AS rn
    FROM    table1
)
,usercity AS 
(
    SELECT  a.mbr_id
            ,a.store_name
            ,a.store_code
            ,a.expense_times
            ,b.last_expense_time
            ,c.city_name
            ,c.province_name
    FROM    RankedExpenses a
    LEFT JOIN table2 b
    ON      a.mbr_id = b.mbr_id
    LEFT JOIN   (
                    SELECT  *
                    FROM    cmdm.dim_pub_store_basic
                    WHERE   ds = '${bizdate}'
                ) c
    ON      a.store_code = c.store_code
    WHERE   rn = 1
)
--
,table22 AS 
(
    SELECT  mbr_id
            ,MONTH(MAX(bill_time)) AS month1
            ,COUNT(1) AS bill_count
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                        ,a.bill_time
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
             ,MONTH(bill_time)
)
,ranked_months AS 
(
    SELECT  *
    FROM    (
                SELECT  mbr_id
                        ,month1
                        ,bill_count
                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_count DESC ) AS rn
                FROM    table22
            ) 
    WHERE   rn = 1
)
--- q
,table222 AS 
(
    SELECT  mbr_id
            ,QUARTER(MAX(bill_time)) AS q1
            ,COUNT(1) AS bill_count
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                        ,a.bill_time
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
             ,MONTH(bill_time)
)
,ranked_q AS 
(
    SELECT  *
    FROM    (
                SELECT  mbr_id
                        ,q1
                        ,bill_count
                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_count DESC ) AS rn
                FROM    table222
            ) 
    WHERE   rn = 1
)
,table2222 AS 
(
    SELECT  mbr_id
            ,WEEKDAY(MAX(bill_time)) AS w1
            ,COUNT(1) AS bill_count
    FROM    (
                SELECT  a.mbr_id
                        ,a.store_name
                        ,a.store_code
                        ,a.bill_time
                FROM    edw_prd.dws_mbr_pos_bill_di a
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
             ,MONTH(bill_time)
)
,ranked_w AS 
(
    SELECT  *
    FROM    (
                SELECT  mbr_id
                        ,w1
                        ,bill_count
                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_count DESC ) AS rn
                FROM    table2222
            ) 
    WHERE   rn = 1
)
,expense_imf AS 
(
    SELECT  mbr_id
            ,AVG(discount_rate) AS avg_discount
            ,AVG(person_cou) AS avg_person
            ,MEDIAN(person_cou) AS median_person
            ,MIN(account_money) AS min_account
            ,MAX(account_money) AS max_account
            ,MEDIAN(account_money) AS median_account
            ,MIN(bill_origin_money - account_money) AS min_reduce
            ,MAX(bill_origin_money - account_money) AS max_reduce
            ,MEDIAN(bill_origin_money - account_money) AS median_reduce
            ,SUM(bill_origin_money - account_money) / SUM(account_money) AS avg_discount_2
            ,SUM(bill_origin_money - account_money) / SUM(person_cou) AS avg_per_discount_2
            ,SUM(account_money) / SUM(person_cou) AS avg_per_account_2
    FROM    edw_prd.dws_mbr_pos_bill_di
    WHERE   ds > '${s_time}'
    AND     ds < '${today}'
    GROUP BY mbr_id
)
,table1v1 AS 
(
    SELECT  mbr_id
            ,city_name
            ,COUNT(1) AS expense_times
    FROM    (
                SELECT  a.mbr_id
                        ,b.city_name
                        ,a.store_code
                FROM    edw_prd.dws_mbr_pos_bill_di a
                LEFT JOIN   (
                                SELECT  *
                                FROM    cmdm.dim_pub_store_basic
                                WHERE   ds = '${bizdate}'
                            ) b
                ON      a.store_code = b.store_code
                WHERE   a.ds > '${s_time}'
                AND     a.ds < '${today}'
            ) 
    GROUP BY mbr_id
             ,city_name
)
,RankedExpensesv1 AS 
(
    SELECT  *
    FROM    (
                SELECT  mbr_id
                        ,city_name
                        ,expense_times
                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY expense_times DESC ) AS rn
                FROM    table1v1
            ) 
    WHERE   rn = 1
)
,usercityv1 AS 
(
    SELECT  mbr_id
            ,city_name
            ,expense_times
    FROM    RankedExpensesv1 a
)
INSERT OVERWRITE TABLE alg_prd.dwd_mbr_marketing_model_feature_v1_df PARTITION (ds = '${bizdate}')
SELECT  a.*
        ,b.city_name
        ,b.province_name
        ,c.month1 AS most_fre_m
        ,c.bill_count AS m_ar_times
        ,d.q1 AS most_freq_q
        ,d.bill_count AS q_ar_times
        ,e1.w1 AS most_freq_w
        ,e1.bill_count AS w_ar_times
        ,e2.avg_discount
        ,e2.avg_person
        ,e2.median_person
        ,e2.min_account
        ,e2.max_account
        ,e2.median_account
        ,e2.min_reduce
        ,e2.max_reduce
        ,e2.median_reduce
        ,e2.avg_discount_2
        ,e2.avg_per_discount_2
        ,e2.avg_per_account_2
        ,e3.city_name AS most_fre_city
        ,e3.expense_times AS city_ar_times
        ,IF(f.member_id IS NOT NULL,1,0) AS is_qw
FROM    last_expense_time a
LEFT JOIN usercity b
ON      a.mbr_id = b.mbr_id
LEFT JOIN ranked_months c
ON      a.mbr_id = c.mbr_id
LEFT JOIN ranked_q d
ON      a.mbr_id = d.mbr_id
LEFT JOIN ranked_w e1
ON      a.mbr_id = e1.mbr_id
LEFT JOIN expense_imf e2
ON      a.mbr_id = e2.mbr_id
LEFT JOIN usercityv1 e3
ON      a.mbr_id = e3.mbr_id
LEFT JOIN   (
                SELECT  member_id
                FROM    volce_cdp.ads_cdp_qiwei_account_relation_df
                WHERE   ds = '${bizdate}'
            ) f
ON      f.member_id = a.mbr_id
;
---