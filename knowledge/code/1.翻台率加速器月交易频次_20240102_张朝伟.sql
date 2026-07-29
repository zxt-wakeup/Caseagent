-- sql逻辑
WITH t_main AS 
(
    SELECT  t_belong_store.mbr_id
            ,t_mbr.mbr_level_name
            ,t_mbr.mbr_level_code
            ,CASE   WHEN t_coupon.mbr_id IS NOT NULL THEN '受策略覆盖'
                    ELSE '未受策略覆盖'
            END AS person_tag
            ,t_belong_store.belong_store_code
            ,t_store.store_name
    FROM    (
                SELECT  mbr_id
                        ,belong_store_code
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = 20240101
            ) t_belong_store
    LEFT JOIN   (
                    SELECT  DISTINCT mbr_id
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     (
                                remark LIKE '%翻台率%'
                                OR      remark LIKE '%加速器%'
                                OR      remark LIKE '%翻台率加速器%'
                    )
                    AND     remark NOT IN ('抖音加速器代金券（叠加）','会员部-总部投放-翻台率提升-90d流失-200-40','会员部-总部投放-翻台率提升-30d=1-299-60','会员部-总部投放-翻台率提升-90d流失-299-60','沉默会员唤醒-低翻台率90天以上-1018','低翻台率门店归属会员抽奖活动-1009','沉默会员唤醒-低翻台率30天内--1018','会员部-总部投放-翻台率提升-30d=1-菜品8折','会员部-总部投放-翻台率提升-30d=1-200-40','沉默会员唤醒-低翻台率30-90天-1018','会员部-总部投放-翻台率提升-90d流失-菜品8折','抖音加速器门店')
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') BETWEEN '20231023' AND '20231231'
                ) t_coupon
    ON      t_belong_store.mbr_id = t_coupon.mbr_id
    LEFT JOIN   (
                    SELECT  mbr_id
                            ,CASE   WHEN mbr_level_name IS NULL THEN '红海'
                                    ELSE mbr_level_name
                            END AS mbr_level_name
                            ,CASE   WHEN mbr_level_code IS NULL THEN '1'
                                    ELSE mbr_level_code
                            END AS mbr_level_code
                    FROM    cmdm.dim_mbr_basic
                    WHERE   ds = 20240101
                ) t_mbr
    ON      t_belong_store.mbr_id = t_mbr.mbr_id
    LEFT JOIN   (
                    SELECT  store_code
                            ,store_name
                    FROM    cmdm.dim_pub_store_basic
                    WHERE   ds = 20240101
                    AND     store_type = '大陆'
                ) t_store
    ON      t_belong_store.belong_store_code = t_store.store_code
)
,t_pos AS 
(
    SELECT  mbr_id
            ,IF(DAYOFWEEK(TO_DATE(ds,'yyyymmdd')) IN (2,3,4,5,6),'工作日','节假日') AS day_type
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202306 THEN pos_id
                    ELSE NULL
            END) AS cnt1
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202307 THEN pos_id
                    ELSE NULL
            END) AS cnt2
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202308 THEN pos_id
                    ELSE NULL
            END) AS cnt3
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202309 THEN pos_id
                    ELSE NULL
            END) AS cnt4
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202310 THEN pos_id
                    ELSE NULL
            END) AS cnt5
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202311 THEN pos_id
                    ELSE NULL
            END) AS cnt6
            ,COUNT(CASE    WHEN SUBSTR(ds,1,6) >= 202312 THEN pos_id
                    ELSE NULL
            END) AS cnt7
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20230601 AND 20231231
    AND     sales_mode = '1'
    AND     busi_table_cou > 0
    AND     store_type = '大陆'
    AND     (
                mbr_id IS NOT NULL
                AND     mbr_id != ''
    )
    AND     pay_status = '2'
    GROUP BY mbr_id
             ,IF(DAYOFWEEK(TO_DATE(ds,'yyyymmdd')) IN (2,3,4,5,6),'工作日','节假日')
) -- part1
SELECT  day_type
        ,group_type
        ,person_tag
        ,mbr_level_code
        ,mbr_level_name
        ,rate1
        ,rate2
        ,rate3
        ,rate4
        ,rate5
        ,rate6
        ,rate7
FROM    (
            SELECT  t3.day_type
                    ,group_type
                    ,person_tag
                    ,mbr_level_code
                    ,mbr_level_name
                    ,SUM(cnt1) / COUNT(DISTINCT IF(cnt1 > 0,t1.mbr_id,NULL)) AS rate1
                    ,SUM(cnt2) / COUNT(DISTINCT IF(cnt2 > 0,t1.mbr_id,NULL)) AS rate2
                    ,SUM(cnt3) / COUNT(DISTINCT IF(cnt3 > 0,t1.mbr_id,NULL)) AS rate3
                    ,SUM(cnt4) / COUNT(DISTINCT IF(cnt4 > 0,t1.mbr_id,NULL)) AS rate4
                    ,SUM(cnt5) / COUNT(DISTINCT IF(cnt5 > 0,t1.mbr_id,NULL)) AS rate5
                    ,SUM(cnt6) / COUNT(DISTINCT IF(cnt6 > 0,t1.mbr_id,NULL)) AS rate6
                    ,SUM(cnt7) / COUNT(DISTINCT IF(cnt7 > 0,t1.mbr_id,NULL)) AS rate7
            FROM    (
                        SELECT  mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,person_tag
                                ,belong_store_code
                                ,store_name
                        FROM    t_main
                    ) t1
            INNER JOIN  (
                            SELECT  store_group group_type
                                    ,store_name
                            FROM    alg_prd_dev.wl_store_group_0102_tmp
                            WHERE   store_group IN ('工作日实验组','节假日实验组')
                            GROUP BY store_group
                                     ,store_name
                        ) t2
            ON      t1.store_name = t2.store_name
            INNER JOIN  (
                            SELECT  mbr_id
                                    ,day_type
                                    ,cnt1
                                    ,cnt2
                                    ,cnt3
                                    ,cnt4
                                    ,cnt5
                                    ,cnt6
                                    ,cnt7
                            FROM    t_pos
                        ) t3
            ON      t1.mbr_id = t3.mbr_id
            WHERE   mbr_level_name IS NOT NULL
            GROUP BY t3.day_type
                     ,group_type
                     ,person_tag
                     ,mbr_level_code
                     ,mbr_level_name
        ) 
WHERE   day_type = SUBSTRING(group_type,1,3)
ORDER BY day_type,group_type,person_tag,mbr_level_code,mbr_level_name -- part2
UNION ALL
SELECT  t3.day_type
        ,group_type
        ,person_tag
        ,mbr_level_code
        ,mbr_level_name
        ,SUM(cnt1) / COUNT(DISTINCT IF(cnt1 > 0,t1.mbr_id,NULL)) AS rate1
        ,SUM(cnt2) / COUNT(DISTINCT IF(cnt2 > 0,t1.mbr_id,NULL)) AS rate2
        ,SUM(cnt3) / COUNT(DISTINCT IF(cnt3 > 0,t1.mbr_id,NULL)) AS rate3
        ,SUM(cnt4) / COUNT(DISTINCT IF(cnt4 > 0,t1.mbr_id,NULL)) AS rate4
        ,SUM(cnt5) / COUNT(DISTINCT IF(cnt5 > 0,t1.mbr_id,NULL)) AS rate5
        ,SUM(cnt6) / COUNT(DISTINCT IF(cnt6 > 0,t1.mbr_id,NULL)) AS rate6
        ,SUM(cnt7) / COUNT(DISTINCT IF(cnt7 > 0,t1.mbr_id,NULL)) AS rate7
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_level_code
                    ,person_tag
                    ,belong_store_code
                    ,store_name
            FROM    t_main
        ) t1
INNER JOIN  (
                SELECT  store_group group_type
                        ,store_name
                FROM    alg_prd_dev.wl_store_group_0102_tmp
                WHERE   store_group IN ('尖刀组','破局型小型门店')
                GROUP BY store_group
                         ,store_name
            ) t2
ON      t1.store_name = t2.store_name
INNER JOIN  (
                SELECT  mbr_id
                        ,'不判断' day_type
                        ,cnt1
                        ,cnt2
                        ,cnt3
                        ,cnt4
                        ,cnt5
                        ,cnt6
                        ,cnt7
                FROM    t_pos
            ) t3
ON      t1.mbr_id = t3.mbr_id
WHERE   mbr_level_name IS NOT NULL
GROUP BY t3.day_type
         ,group_type
         ,person_tag
         ,mbr_level_code
         ,mbr_level_name
ORDER BY day_type,group_type,person_tag,mbr_level_code,mbr_level_name -- part3
UNION ALL
SELECT  day_type
        ,group_type
        ,person_tag
        ,mbr_level_code
        ,mbr_level_name
        ,rate1
        ,rate2
        ,rate3
        ,rate4
        ,rate5
        ,rate6
        ,rate7
FROM    (
            SELECT  t3.day_type
                    ,group_type
                    ,person_tag
                    ,mbr_level_code
                    ,mbr_level_name
                    ,SUM(cnt1) / COUNT(DISTINCT IF(cnt1 > 0,t1.mbr_id,NULL)) AS rate1
                    ,SUM(cnt2) / COUNT(DISTINCT IF(cnt2 > 0,t1.mbr_id,NULL)) AS rate2
                    ,SUM(cnt3) / COUNT(DISTINCT IF(cnt3 > 0,t1.mbr_id,NULL)) AS rate3
                    ,SUM(cnt4) / COUNT(DISTINCT IF(cnt4 > 0,t1.mbr_id,NULL)) AS rate4
                    ,SUM(cnt5) / COUNT(DISTINCT IF(cnt5 > 0,t1.mbr_id,NULL)) AS rate5
                    ,SUM(cnt6) / COUNT(DISTINCT IF(cnt6 > 0,t1.mbr_id,NULL)) AS rate6
                    ,SUM(cnt7) / COUNT(DISTINCT IF(cnt7 > 0,t1.mbr_id,NULL)) AS rate7
            FROM    (
                        SELECT  mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,'不判断' person_tag
                                ,belong_store_code
                                ,store_name
                        FROM    t_main
                    ) t1
            INNER JOIN  (
                            SELECT  store_group group_type
                                    ,store_name
                            FROM    alg_prd_dev.wl_store_group_0102_tmp
                            WHERE   store_group IN ('工作日对照组','节假日对照组')
                            GROUP BY store_group
                                     ,store_name
                        ) t2
            ON      t1.store_name = t2.store_name
            INNER JOIN  (
                            SELECT  mbr_id
                                    ,day_type
                                    ,cnt1
                                    ,cnt2
                                    ,cnt3
                                    ,cnt4
                                    ,cnt5
                                    ,cnt6
                                    ,cnt7
                            FROM    t_pos
                        ) t3
            ON      t1.mbr_id = t3.mbr_id
            WHERE   mbr_level_name IS NOT NULL
            GROUP BY t3.day_type
                     ,group_type
                     ,person_tag
                     ,mbr_level_code
                     ,mbr_level_name
        ) 
WHERE   day_type = SUBSTRING(group_type,1,3)
ORDER BY day_type,group_type,person_tag,mbr_level_code,mbr_level_name -- part4
UNION ALL
SELECT  t3.day_type
        ,'大盘' group_type
        ,person_tag
        ,mbr_level_code
        ,mbr_level_name
        ,SUM(cnt1) / COUNT(DISTINCT IF(cnt1 > 0,t1.mbr_id,NULL)) AS rate1
        ,SUM(cnt2) / COUNT(DISTINCT IF(cnt2 > 0,t1.mbr_id,NULL)) AS rate2
        ,SUM(cnt3) / COUNT(DISTINCT IF(cnt3 > 0,t1.mbr_id,NULL)) AS rate3
        ,SUM(cnt4) / COUNT(DISTINCT IF(cnt4 > 0,t1.mbr_id,NULL)) AS rate4
        ,SUM(cnt5) / COUNT(DISTINCT IF(cnt5 > 0,t1.mbr_id,NULL)) AS rate5
        ,SUM(cnt6) / COUNT(DISTINCT IF(cnt6 > 0,t1.mbr_id,NULL)) AS rate6
        ,SUM(cnt7) / COUNT(DISTINCT IF(cnt7 > 0,t1.mbr_id,NULL)) AS rate7
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_level_code
                    ,'不判断' person_tag
                    ,belong_store_code
                    ,store_name
            FROM    t_main
        ) t1
INNER JOIN  (
                SELECT  mbr_id
                        ,day_type
                        ,cnt1
                        ,cnt2
                        ,cnt3
                        ,cnt4
                        ,cnt5
                        ,cnt6
                        ,cnt7
                FROM    t_pos
            ) t3
ON      t1.mbr_id = t3.mbr_id
WHERE   mbr_level_name IS NOT NULL
GROUP BY t3.day_type
         ,person_tag
         ,mbr_level_code
         ,mbr_level_name
ORDER BY day_type,group_type,person_tag,mbr_level_code,mbr_level_name
;

-- 创建临时表
CREATE TABLE IF NOT EXISTS alg_prd_dev.wl_store_group_0102_tmp
(
    store_group  STRING COMMENT '门店分组'
    ,store_name  STRING COMMENT '门店名称'
)
STORED AS ALIORC
LIFECYCLE 3
;




