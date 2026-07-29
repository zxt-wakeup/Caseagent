DDL
DROP TABLE udi_dev.assess_table_cou_goal
;
CREATE TABLE udi_dev.assess_table_cou_goal
(
    id              STRING COMMENT '排序'
    ,activity_type1 STRING COMMENT '权益类型'
    ,goal_table_cou STRING COMMENT '考核桌数目标'
)
PARTITIONED BY 
(
    ms              STRING
)
STORED AS aliorc
TBLPROPERTIES ('comment' = '考核桌数目标_月表')
;
INSERT OVERWRITE TABLE udi_dev.assess_table_cou_goal PARTITION (ms = 202310)
SELECT  1
        ,'唤醒流失'
        ,149633
UNION ALL
SELECT  2
        ,'唤醒促活'
        ,126200
UNION ALL
SELECT  3
        ,'Super星期三(会员日)'
        ,17450
UNION ALL
SELECT  4
        ,'会员私域营销'
        ,64864
UNION ALL
SELECT  5
        ,'目标'
        ,358147
;
SELECT  *
FROM    udi_dev.assess_table_cou_goal
WHERE   ms = '${cur_month}'
;
--汇总看板
SELECT  activity_owner
        ,activity_type2
        ,CAST(goal_table_cou AS DOUBLE) goal_table_cou
        ,SUM(busi_table_cou_weight) assess_table_cou_total
        ,CONCAT(
               round((SUM(busi_table_cou_weight) / goal_table_cou) * 100,2)
        ,'%') assess_table_cou_total_rate
        ,SUM(table_num_assess_weight) table_num_assess_weight_total
        ,CONCAT(
               round((SUM(table_num_assess_weight) / goal_table_cou) * 100,2)
        ,'%') table_num_assess_weight_total_rate
        ,round(SUM(IF(SUBSTR(ds2,-2) = '01',busi_table_cou_weight,0)),2) AS this_month_01_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '01',table_num_assess_weight,0)),2) AS this_month_01_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '02',busi_table_cou_weight,0)),2) AS this_month_02_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '02',table_num_assess_weight,0)),2) AS this_month_02_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '03',busi_table_cou_weight,0)),2) AS this_month_03_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '03',table_num_assess_weight,0)),2) AS this_month_03_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '04',busi_table_cou_weight,0)),2) AS this_month_04_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '04',table_num_assess_weight,0)),2) AS this_month_04_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '05',busi_table_cou_weight,0)),2) AS this_month_05_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '05',table_num_assess_weight,0)),2) AS this_month_05_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '06',busi_table_cou_weight,0)),2) AS this_month_06_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '06',table_num_assess_weight,0)),2) AS this_month_06_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '07',busi_table_cou_weight,0)),2) AS this_month_07_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '07',table_num_assess_weight,0)),2) AS this_month_07_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '08',busi_table_cou_weight,0)),2) AS this_month_08_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '08',table_num_assess_weight,0)),2) AS this_month_08_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '09',busi_table_cou_weight,0)),2) AS this_month_09_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '09',table_num_assess_weight,0)),2) AS this_month_09_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '10',busi_table_cou_weight,0)),2) AS this_month_10_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '10',table_num_assess_weight,0)),2) AS this_month_10_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '11',busi_table_cou_weight,0)),2) AS this_month_11_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '11',table_num_assess_weight,0)),2) AS this_month_11_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '12',busi_table_cou_weight,0)),2) AS this_month_12_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '12',table_num_assess_weight,0)),2) AS this_month_12_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '13',busi_table_cou_weight,0)),2) AS this_month_13_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '13',table_num_assess_weight,0)),2) AS this_month_13_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '14',busi_table_cou_weight,0)),2) AS this_month_14_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '14',table_num_assess_weight,0)),2) AS this_month_14_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '15',busi_table_cou_weight,0)),2) AS this_month_15_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '15',table_num_assess_weight,0)),2) AS this_month_15_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '16',busi_table_cou_weight,0)),2) AS this_month_16_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '16',table_num_assess_weight,0)),2) AS this_month_16_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '17',busi_table_cou_weight,0)),2) AS this_month_17_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '17',table_num_assess_weight,0)),2) AS this_month_17_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '18',busi_table_cou_weight,0)),2) AS this_month_18_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '18',table_num_assess_weight,0)),2) AS this_month_18_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '19',busi_table_cou_weight,0)),2) AS this_month_19_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '19',table_num_assess_weight,0)),2) AS this_month_19_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '20',busi_table_cou_weight,0)),2) AS this_month_20_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '20',table_num_assess_weight,0)),2) AS this_month_20_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '21',busi_table_cou_weight,0)),2) AS this_month_21_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '21',table_num_assess_weight,0)),2) AS this_month_21_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '22',busi_table_cou_weight,0)),2) AS this_month_22_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '22',table_num_assess_weight,0)),2) AS this_month_22_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '23',busi_table_cou_weight,0)),2) AS this_month_23_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '23',table_num_assess_weight,0)),2) AS this_month_23_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '24',busi_table_cou_weight,0)),2) AS this_month_24_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '24',table_num_assess_weight,0)),2) AS this_month_24_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '25',busi_table_cou_weight,0)),2) AS this_month_25_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '25',table_num_assess_weight,0)),2) AS this_month_25_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '26',busi_table_cou_weight,0)),2) AS this_month_26_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '26',table_num_assess_weight,0)),2) AS this_month_26_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '27',busi_table_cou_weight,0)),2) AS this_month_27_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '27',table_num_assess_weight,0)),2) AS this_month_27_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '28',busi_table_cou_weight,0)),2) AS this_month_28_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '28',table_num_assess_weight,0)),2) AS this_month_28_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '29',busi_table_cou_weight,0)),2) AS this_month_29_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '29',table_num_assess_weight,0)),2) AS this_month_29_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '30',busi_table_cou_weight,0)),2) AS this_month_30_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '30',table_num_assess_weight,0)),2) AS this_month_30_assess_table_cou_table_num_assess
        ,round(SUM(IF(SUBSTR(ds2,-2) = '31',busi_table_cou_weight,0)),2) AS this_month_31_assess_table_cou
        ,round(SUM(IF(SUBSTR(ds2,-2) = '31',table_num_assess_weight,0)),2) AS this_month_31_assess_table_cou_table_num_assess
FROM    (
            SELECT  id
                    ,goal_table_cou
                    ,activity_type1 activity_type2
            FROM    udi_dev.assess_table_cou_goal
            WHERE   ms = '${cur_month}'
        ) t1
LEFT JOIN   (
                SELECT  TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd') AS ds2
                        ,CASE   WHEN activity_name LIKE '%沉默会员%' THEN '陈婧怡/辛靖'
                                WHEN activity_name LIKE '%促活%' THEN '陈婧怡/辛靖'
                                WHEN activity_name LIKE '%周三会员日%' THEN '陈婧怡/祝云龙'
                                WHEN activity_name LIKE '%私域-10月%' THEN '祝云龙'
                        END AS activity_owner
                        ,CASE   WHEN activity_name LIKE '%沉默会员%' THEN '唤醒流失'
                                WHEN activity_name LIKE '%促活%' THEN '唤醒促活'
                                WHEN activity_name LIKE '%周三会员日%' THEN 'Super星期三(会员日)'
                                WHEN activity_name LIKE '%私域-10月%' THEN '会员私域营销'
                        END AS activity_type1
                        ,busi_table_cou_weight
                        ,table_num_assess_weight
                        ,store_code
                FROM    uds.ads_mbr_member_bill_channel_weight_mi
                WHERE   ms > 0
                AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
                UNION ALL
                SELECT  TO_CHAR(CAST(adb_time AS DATETIME),'yyyymmdd') AS ds2
                        ,CASE   WHEN activity_name LIKE '%沉默会员%' THEN '合计'
                                WHEN activity_name LIKE '%促活%' THEN '合计'
                                WHEN activity_name LIKE '%周三会员日%' THEN '合计'
                                WHEN activity_name LIKE '%私域-10月%' THEN '合计'
                        END AS activity_owner
                        ,CASE   WHEN activity_name LIKE '%沉默会员%' THEN '目标'
                                WHEN activity_name LIKE '%促活%' THEN '目标'
                                WHEN activity_name LIKE '%周三会员日%' THEN '目标'
                                WHEN activity_name LIKE '%私域-10月%' THEN '目标'
                        END AS activity_type1
                        ,busi_table_cou_weight
                        ,table_num_assess_weight
                        ,store_code
                FROM    uds.ads_mbr_member_bill_channel_weight_mi
                WHERE   ms > 0
                AND     REPLACE(SUBSTR(adb_time,1,7),'-','') = '${cur_month}'
            ) t2
ON      t1.activity_type2 = t2.activity_type1
LEFT JOIN   (
                SELECT  DISTINCT store_code
                FROM    uds.ads_pub_grant_store_df
                WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df') --AND     manager_region_name NOT IN ('冯湘洛','刘林毅','周兆呈','周浩运','朱轩宜','杨立','王淼','谢亚萍')
            ) t3
ON      t2.store_code = t3.store_code
AND     activity_owner IS NOT NULL
AND     activity_type1 IS NOT NULL
GROUP BY activity_owner
         ,activity_type2
         ,goal_table_cou
         ,id
ORDER BY id
;

