-- 1、2023年会员消费次数占比情况：0-5：6-10：10以上，分别对应的人数是多少
-- 2、2023年平均聚餐人数会员占比情况：0-3次：4-6次；7-9次；9以上的，分别对应的人数是多少
-- 3、2023年会员消费次数TOP10城市排名
-- 4、2023年会员最晚消费时间占比情况：晚间12点前：12点到次日2点：2点到次日4点：次日4点后，分别对应的人数是多少
-- 5、2023年、2022年会员庆生人数分别为多少
-- 6、2023年会员最爱菜品TOP10
-- 1、2023年会员消费次数占比情况：0-5：6-10：10以上，分别对应的人数是多少
SELECT  CASE    WHEN 本年消费次数 BETWEEN 0 AND 5 THEN '消费次数:0-5'
                WHEN 本年消费次数 BETWEEN 6 AND 10 THEN '消费次数:6-10'
                WHEN 本年消费次数 > 10 THEN '消费次数:10以上'
                ELSE NULL
        END AS 2023年会员消费次数占比
        ,COUNT(DISTINCT 会员ID) 人数
FROM    alg_prd_dev.2023_annual_1231_all_crm
GROUP BY CASE   WHEN 本年消费次数 BETWEEN 0 AND 5 THEN '消费次数:0-5'
        WHEN 本年消费次数 BETWEEN 6 AND 10 THEN '消费次数:6-10'
        WHEN 本年消费次数 > 10 THEN '消费次数:10以上'
        ELSE NULL
END
;

-- 2、2023年平均聚餐人数会员占比情况：0-3次：4-6次；7-9次；9以上的，分别对应的人数是多少
SELECT  CASE    WHEN 平均就餐人数 BETWEEN 0 AND 3 THEN '平均就餐人数:0-3'
                WHEN 平均就餐人数 BETWEEN 4 AND 6 THEN '平均就餐人数:4-6'
                WHEN 平均就餐人数 BETWEEN 7 AND 9 THEN '平均就餐人数:7-9'
                WHEN 平均就餐人数 > 9 THEN '平均就餐人数:9以上'
                ELSE NULL
        END AS 2023年平均聚餐人数会员占比
        ,COUNT(DISTINCT 会员ID) 人数
FROM    alg_prd_dev.2023_annual_1231_all_crm
GROUP BY CASE   WHEN 平均就餐人数 BETWEEN 0 AND 3 THEN '平均就餐人数:0-3'
        WHEN 平均就餐人数 BETWEEN 4 AND 6 THEN '平均就餐人数:4-6'
        WHEN 平均就餐人数 BETWEEN 7 AND 9 THEN '平均就餐人数:7-9'
        WHEN 平均就餐人数 > 9 THEN '平均就餐人数:9以上'
        ELSE NULL
END
;

-- 3、2023年会员消费次数TOP10城市排名
SELECT  t2.city_name 城市
        ,COUNT(DISTINCT t1.mbr_id) 会员消费次数
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_mbr_score_detail_df
            WHERE   ds = '${bizdate}'
            AND     change_type = 1
            AND     (
                        source_code IN (1,14)
                        OR      (
                                    source_code = 108
                                    AND     source_subtype_code = 14
                        )
            )
            AND     TO_CHAR(create_time,'yyyy') = '2023'
        ) t1
LEFT OUTER JOIN (
                    SELECT  store_code
                            ,city_name -- 城市名称
                    FROM    cmdm.dim_pub_store_basic_lite
                    WHERE   ds = '${bizdate}'
                ) t2
ON      t1.store_code = t2.store_code
GROUP BY t2.city_name
ORDER BY 会员消费次数 DESC
LIMIT   100
;

-- 4、2023年会员最晚消费时间占比情况：晚间12点前：12点到次日2点：2点到次日4点：次日4点后，分别对应的人数是多少
SELECT  CASE    WHEN SUBSTR(最晚消费时间,12,5) >= '08:00'
                    AND SUBSTR(最晚消费时间,12,5) <= '23:59' THEN '晚间12点前'
                WHEN SUBSTR(最晚消费时间,12,5) <= '02:00' THEN '12点到次日2点'
                WHEN SUBSTR(最晚消费时间,12,5) <= '04:00' THEN '2点到次日4点'
                WHEN SUBSTR(最晚消费时间,12,5) > '04:00' THEN '次日4点后'
                ELSE NULL
        END AS 2023年会员最晚消费时间占比
        ,COUNT(DISTINCT 会员ID) 人数
FROM    (
            SELECT  mbr_id 会员ID
                    ,create_time AS 最晚消费时间
            FROM    (
                        SELECT  mbr_id
                                ,create_time
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY SUBSTR(DATEADD(create_time,-8,'HH'),12,5) DESC ) AS rn
                        FROM    edw_prd.dwd_mbr_score_detail_df
                        WHERE   ds = '${bizdate}'
                        AND     change_type = 1
                        AND     (
                                    source_code IN (1,14)
                                    OR      (
                                                source_code = 108
                                                AND     source_subtype_code = 14
                                    )
                        )
                        AND     TO_CHAR(create_time,'yyyy') = '2023'
                    ) temp
            WHERE   rn = 1
        ) t
GROUP BY CASE   WHEN SUBSTR(最晚消费时间,12,5) >= '08:00'
            AND SUBSTR(最晚消费时间,12,5) <= '23:59' THEN '晚间12点前'
        WHEN SUBSTR(最晚消费时间,12,5) <= '02:00' THEN '12点到次日2点'
        WHEN SUBSTR(最晚消费时间,12,5) <= '04:00' THEN '2点到次日4点'
        WHEN SUBSTR(最晚消费时间,12,5) > '04:00' THEN '次日4点后'
        ELSE NULL
END
;

-- 5、2023年、2022年会员庆生人数分别为多少
SELECT  会员生日消费人数 AS 2023年会员庆生人数
FROM    alg_prd_dev.2023_annual_1231_all_crm_02
LIMIT   1
;

SELECT  *
FROM    edw_prd.dwd_trd_order_di
;

WITH dwd_trd_order_di_temp AS 
(
    SELECT  DISTINCT 年份
            ,mbr_id
    FROM    (
                SELECT  TO_CHAR(bill_time,'yyyy') AS 年份
                        ,pos_id
                        ,mbr_id
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds BETWEEN 20211231 AND 20240101
                AND     TO_CHAR(bill_time,'yyyy') IN ('2022','2023')
                AND     mbr_id IS NOT NULL
                AND     mbr_id != ''
                AND     store_type = '大陆'
                AND     pay_status = 2
                AND     sales_mode = 1
                GROUP BY TO_CHAR(bill_time,'yyyy')
                         ,pos_id
                         ,mbr_id
            ) t1
    INNER JOIN  (
                    SELECT  DISTINCT pos_id
                    FROM    edw_prd.dwd_trd_order_di
                    WHERE   ds BETWEEN 20220101 AND 20231231
                    AND     dish_type IN ('1','3')
                    AND     dish_name = '长寿面'
                ) t2
    ON      t1.pos_id = t2.pos_id
)
SELECT  年份
        ,COUNT(DISTINCT mbr_id)
FROM    (
            SELECT  年份
                    ,mbr_id
            FROM    dwd_trd_order_di_temp
            UNION ALL
            SELECT  t1.年份
                    ,t1.mbr_id
            FROM    (
                        SELECT  TO_CHAR(create_date,'yyyy') 年份
                                ,customer_key AS mbr_id
                                ,create_date
                        FROM    udi.ods_trade_order_main_di
                        WHERE   ds = '${bizdate}'
                        AND     country IN ('CN')
                        AND     TO_CHAR(create_date,'yyyy') IN ('2022','2023')
                    ) t1
            LEFT OUTER JOIN (
                                SELECT  mbr_id -- 会员ID
                                        ,birthday_solar
                                FROM    cmdm.dim_mbr_basic
                                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                                AND     mbr_status_name IN ('有效','潜在')
                            ) t2
            ON      t1.mbr_id = t2.mbr_id
            WHERE   TO_CHAR(t1.create_date,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd')
        ) temp
GROUP BY 年份
;

-- 6、2023年会员最爱菜品TOP10
SELECT  REGEXP_REPLACE(dish_full_name,'\\[.+\\]|【.+】|\\(.+\\)|（.+）','') AS 菜品名称
        ,SUM(quantity) AS 总下单次数
FROM    uds_dev.dwd_trd_order_di_temp t1
LEFT OUTER JOIN (
                    SELECT  dish_code
                    FROM    UAT.out_dish_2023_tmp
                    GROUP BY dish_code
                ) t2
ON      t1.dish_code = t2.dish_code
WHERE   NVL(dish_abnormal_status,'') != 'retreat'
AND     dish_full_name NOT LIKE '%小料%'
AND     dish_full_name NOT LIKE '%服务员%'
AND     dish_full_name NOT LIKE '%饮料%'
AND     dish_full_name NOT LIKE '%小料%'
AND     dish_full_name NOT LIKE '%清水锅%'
AND     t2.dish_code IS NULL
GROUP BY REGEXP_REPLACE(dish_full_name,'\\[.+\\]|【.+】|\\(.+\\)|（.+）','')
ORDER BY 总下单次数 DESC
LIMIT   100
;

-- 极值
SELECT  IF(本年消费金额 = 0,'未消费人数','有消费人数') AS data_type
        ,COUNT(*) AS 表总数
        ,MIN(注册时间) AS 最小_注册时间
        ,MAX(注册时间) AS 最大_注册时间
        ,CAST(MAX(历史消费次数) AS STRING) AS 最大_历史消费次数
        ,CAST(MAX(本年消费次数) AS STRING) AS 最大_本年消费次数
        ,MAX(历史消费金额) AS 最大_历史消费金额
        ,MAX(本年消费金额) AS 最大_本年消费金额
        ,MAX(全国排名) AS 最大_全国排名
        ,MAX(省份排名) AS 最大_省份排名
        ,MAX(城市排名) AS 最大_城市排名
        ,MAX(CAST(REPLACE(全国打败比例,'%','') AS DOUBLE)) AS 最大_全国打败比例
        ,CAST(MAX(平均就餐人数) AS STRING) AS 最大_平均就餐人数
        ,CAST(MAX(消费省份数) AS STRING) AS 最大_消费省份数
        ,MAX(海底捞有门店的省份数) AS 最大_海底捞有门店的省份数
        ,CAST(MAX(消费城市数) AS STRING) AS 最大_消费城市数
        ,CAST(MAX(消费门店数) AS STRING) AS 最大_消费门店数
        ,MAX(最高一次消费金额) AS 最大_最高一次消费金额
        ,CAST(MIN(最晚消费时间) AS STRING) AS 最小_最晚消费时间
        ,CAST(MAX(最晚消费时间) AS STRING) AS 最大_最晚消费时间
        ,COUNT(IF(特殊节日均消费会员数 = 1,会员id,NULL)) AS 特殊节日均消费会员数
        ,MAX(会员生日消费人数) AS 最大_会员生日消费人数
        ,CAST(MAX(全年最爱菜品) AS STRING) AS 最大_全年最爱菜品
        ,CAST(MAX(全年最爱菜品的消费次数) AS STRING) AS 最大_全年最爱菜品的消费次数
FROM    alg_prd_dev.2023_annual_1231_all_crm_02
GROUP BY IF(本年消费金额 = 0,'未消费人数','有消费人数')
;

SELECT  *
FROM    alg_prd_dev.2023_annual_1231_all_crm_02
WHERE   本年消费金额 = 0
AND     全国排名 IS NOT NULL
LIMIT   100
;

-- 2129明细
-- 2129 提供会员id，归属门店，归属大区，消费最多门店，消费最多大区
WITH store_tmp AS 
(
    SELECT  DISTINCT manager_region_name
            ,store_code
            ,store_name
            ,store_nickname
    FROM    cmdm.dim_pub_store_basic
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT  t1.会员ID
        ,t2.belong_store_name 归属门店
        ,t3.manager_region_name 归属大区
        ,t1.最多消费门店名 最多消费门店名_别名
FROM    (
            SELECT  会员ID
                    ,最多消费门店名
            FROM    alg_prd_dev.2023_annual_1231_all_crm
            WHERE   特殊节日均消费会员数 = 1
        ) t1
LEFT JOIN   (
                SELECT DISTINCT  mbr_id
                        ,belong_store_name -- 归属门店
                        ,belong_store_code
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
            ) t2
ON      t1.会员ID = t2.mbr_id
LEFT JOIN store_tmp t3
ON      t2.belong_store_code = t3.store_code
;

-- top500
-- top500，标记内部员工，会员状态
-- 23年消费金额降序取500，所有字段全查，标记会员最近状态及内部员工
SELECT  CONCAT('A_',会员id) 会员id
        ,是否内部员工
        ,状态名称
        ,注册时间
        ,第多少位会员
        ,陪伴天数
        ,历史消费次数
        ,本年消费次数
        ,历史消费金额
        ,本年消费金额
        ,全国排名
        ,归属省份
        ,省份排名
        ,归属城市
        ,城市排名
        ,全国打败比例
        ,平均就餐人数
        ,消费省份数
        ,海底捞有门店的省份数
        ,有门店省份占比
        ,消费城市数
        ,消费门店数
        ,最多消费门店名
        ,最高一次消费金额
        ,最晚消费时间
        ,最晚消费时间段
        ,消费时间段内的消费次数
        ,特殊节日均消费会员数
        ,会员生日消费人数
        ,第一季度最爱菜品
        ,第二季度最爱菜品
        ,第三季度最爱菜品
        ,第四季度最爱菜品
        ,全年最爱菜品
        ,全年最爱菜品的消费次数
        ,新品尝鲜过的前五
        ,平均账单金额
        ,最高销售新品名称
        ,最高新品售出多少份
FROM    (
            SELECT  *
            FROM    alg_prd_dev.2023_annual_1231_all_crm
            WHERE   本年消费金额 > 0
            ORDER BY 本年消费金额 DESC
            LIMIT   500
        ) t1
LEFT JOIN   (
                SELECT  mbr_id -- 会员ID
                        ,is_emp 是否内部员工
                        ,mbr_status_name 状态名称
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                AND     mbr_status_name IN ('有效','潜在','禁用','作废')
            ) t2
ON      t1.会员id = t2.mbr_id
ORDER BY 本年消费金额 DESC
;

