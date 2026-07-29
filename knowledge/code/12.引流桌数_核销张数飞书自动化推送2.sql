-- 门店沉默唤醒活动引流考核桌数
SELECT  manager_region_name
        ,store_name
        ,round(SUM(table_num_assess_weight),2) table_num_assess_weight_total
        ,round(SUM(IF(SUBSTR(ds2,-2) = '01',table_num_assess_weight,0)),2) AS this_month_01_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '01',verify_coupon_nums,0)),2) AS this_month_01_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '02',table_num_assess_weight,0)),2) AS this_month_02_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '02',verify_coupon_nums,0)),2) AS this_month_02_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '03',table_num_assess_weight,0)),2) AS this_month_03_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '03',verify_coupon_nums,0)),2) AS this_month_03_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '04',table_num_assess_weight,0)),2) AS this_month_04_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '04',verify_coupon_nums,0)),2) AS this_month_04_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '05',table_num_assess_weight,0)),2) AS this_month_05_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '05',verify_coupon_nums,0)),2) AS this_month_05_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '06',table_num_assess_weight,0)),2) AS this_month_06_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '06',verify_coupon_nums,0)),2) AS this_month_06_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '07',table_num_assess_weight,0)),2) AS this_month_07_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '07',verify_coupon_nums,0)),2) AS this_month_07_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '08',table_num_assess_weight,0)),2) AS this_month_08_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '08',verify_coupon_nums,0)),2) AS this_month_08_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '09',table_num_assess_weight,0)),2) AS this_month_09_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '09',verify_coupon_nums,0)),2) AS this_month_09_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '10',table_num_assess_weight,0)),2) AS this_month_10_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '10',verify_coupon_nums,0)),2) AS this_month_10_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '11',table_num_assess_weight,0)),2) AS this_month_11_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '11',verify_coupon_nums,0)),2) AS this_month_11_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '12',table_num_assess_weight,0)),2) AS this_month_12_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '12',verify_coupon_nums,0)),2) AS this_month_12_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '13',table_num_assess_weight,0)),2) AS this_month_13_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '13',verify_coupon_nums,0)),2) AS this_month_13_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '14',table_num_assess_weight,0)),2) AS this_month_14_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '14',verify_coupon_nums,0)),2) AS this_month_14_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '15',table_num_assess_weight,0)),2) AS this_month_15_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '15',verify_coupon_nums,0)),2) AS this_month_15_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '16',table_num_assess_weight,0)),2) AS this_month_16_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '16',verify_coupon_nums,0)),2) AS this_month_16_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '17',table_num_assess_weight,0)),2) AS this_month_17_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '17',verify_coupon_nums,0)),2) AS this_month_17_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '18',table_num_assess_weight,0)),2) AS this_month_18_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '18',verify_coupon_nums,0)),2) AS this_month_18_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '19',table_num_assess_weight,0)),2) AS this_month_19_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '19',verify_coupon_nums,0)),2) AS this_month_19_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '20',table_num_assess_weight,0)),2) AS this_month_20_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '20',verify_coupon_nums,0)),2) AS this_month_20_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '21',table_num_assess_weight,0)),2) AS this_month_21_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '21',verify_coupon_nums,0)),2) AS this_month_21_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '22',table_num_assess_weight,0)),2) AS this_month_22_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '22',verify_coupon_nums,0)),2) AS this_month_22_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '23',table_num_assess_weight,0)),2) AS this_month_23_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '23',verify_coupon_nums,0)),2) AS this_month_23_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '24',table_num_assess_weight,0)),2) AS this_month_24_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '24',verify_coupon_nums,0)),2) AS this_month_24_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '25',table_num_assess_weight,0)),2) AS this_month_25_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '25',verify_coupon_nums,0)),2) AS this_month_25_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '26',table_num_assess_weight,0)),2) AS this_month_26_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '26',verify_coupon_nums,0)),2) AS this_month_26_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '27',table_num_assess_weight,0)),2) AS this_month_27_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '27',verify_coupon_nums,0)),2) AS this_month_27_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '28',table_num_assess_weight,0)),2) AS this_month_28_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '28',verify_coupon_nums,0)),2) AS this_month_28_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '29',table_num_assess_weight,0)),2) AS this_month_29_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '29',verify_coupon_nums,0)),2) AS this_month_29_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '30',table_num_assess_weight,0)),2) AS this_month_30_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '30',verify_coupon_nums,0)),2) AS this_month_30_verify_coupon_nums
        ,round(SUM(IF(SUBSTR(ds2,-2) = '31',table_num_assess_weight,0)),2) AS this_month_31_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds,-2) = '31',verify_coupon_nums,0)),2) AS this_month_31_verify_coupon_nums
FROM    (
            SELECT  DISTINCT store_code store_code1
                    ,manager_region_name
            FROM    uds.ads_pub_grant_store_df
            WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df')
            UNION ALL
            SELECT  'ALL' store_code
                    ,'总计' manager_region_name
        ) t0
LEFT JOIN   (
                SELECT  TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd') AS ds2
                        ,store_code
                        ,store_name
                        ,SUM(table_num_assess_weight) table_num_assess_weight
                FROM    uds.ads_mbr_member_bill_channel_weight_mi
                WHERE   ms > 0
                AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
                AND     activity_name LIKE '%沉默会员%'
                GROUP BY TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd')
                         ,store_code
                         ,store_name
                UNION ALL
                SELECT  TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd') AS ds2
                        ,'ALL' store_code
                        ,'总计' store_name
                        ,SUM(table_num_assess_weight) table_num_assess_weight
                FROM    uds.ads_mbr_member_bill_channel_weight_mi
                WHERE   ms > 0
                AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
                AND     activity_name LIKE '%沉默会员%'
                GROUP BY TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd')
            ) t1
ON      t0.store_code1 = t1.store_code
LEFT JOIN   (
                SELECT  adb_time ds
                        ,belong_store_name
                        ,SUM(verify_coupon_nums) verify_coupon_nums
                FROM    uds.ads_mbr_coupon_hx_detail_df
                WHERE   ds = MAX_PT('uds.ads_mbr_coupon_hx_detail_df')
                AND     SUBSTR(adb_time,1,6) = '${cur_month}'
                AND     activity_name LIKE '%沉默会员%'
                GROUP BY adb_time
                         ,belong_store_name
                UNION ALL
                SELECT  adb_time ds
                        ,'总计' belong_store_name
                        ,SUM(verify_coupon_nums) verify_coupon_nums
                FROM    uds.ads_mbr_coupon_hx_detail_df
                WHERE   ds = MAX_PT('uds.ads_mbr_coupon_hx_detail_df')
                AND     SUBSTR(adb_time,1,6) = '${cur_month}'
                AND     activity_name LIKE '%沉默会员%'
                GROUP BY adb_time
            ) t1_2
ON      t1.ds2 = t1_2.ds
AND     t1.store_name = t1_2.belong_store_name
GROUP BY manager_region_name
         ,store_name
         ,store_code
ORDER BY store_code DESC
;

-- SELECT  ds
--         ,belong_store_name
--         ,SUM(verify_coupon_nums)
-- FROM    uds.ads_mbr_coupon_hx_detail_df
-- WHERE   SUBSTR(ds,1,6) = '${cur_month}'
-- GROUP BY ds
--          ,belong_store_name
-- ;
SELECT  SUM(table_num_assess_weight)
FROM    uds.ads_mbr_member_bill_channel_weight_mi
WHERE   ms > 0
AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
AND     activity_name LIKE '%沉默会员%'
;

SELECT  TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd') AS ds2
        ,store_code
        ,store_name
        ,SUM(table_num_assess_weight) table_num_assess_weight
FROM    uds.ads_mbr_member_bill_channel_weight_mi
WHERE   ms > 0
AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
AND     activity_name LIKE '%沉默会员%'
GROUP BY TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd')
         ,store_code
         ,store_name
;


