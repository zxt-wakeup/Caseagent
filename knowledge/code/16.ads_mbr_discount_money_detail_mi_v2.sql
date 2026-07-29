-- 对数
SELECT  SUM(account_actual_ti) AS account_actual_ti
        ,SUM(busi_table_num_weight) AS busi_table_num_weight
        ,SUM(table_num_assess_weight) AS table_num_assess_weight
FROM    uds_dev.ads_mbr_discount_money_detail_mi_v2
WHERE   ms = 202310
UNION ALL
SELECT  SUM(buss_income_total_ti) AS buss_income_total_ti
        ,SUM(buss_table_num_total_mainland) AS buss_table_num_total_mainland
        ,SUM(buss_table_assess) AS buss_table_assess
FROM    uds.ads_trd_assess_daily_report_mi
WHERE   ms = 202310
;

SELECT  COUNT(1)
FROM    uds_dev.ads_mbr_discount_money_detail_mi_v2
WHERE   ms = 202310
;