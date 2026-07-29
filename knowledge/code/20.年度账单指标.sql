-- 对数
SELECT  会员ID
        ,COUNT(1) AS cnt
FROM    alg_prd_dev.2023_annual_1231
GROUP BY 会员ID
HAVING  cnt > 1
;

SELECT  COUNT(1) AS cnt
FROM    alg_prd_dev.2023_annual_1231
;

SELECT  COUNT(DISTINCT mbr_id)
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN 20221231
AND     20240101
AND     TO_CHAR(busi_date,'yyyy') = '2023'
AND     mbr_id IS NOT NULL
AND     mbr_id != ''
AND     store_type = '大陆'
AND     pay_status = 2
AND     sales_mode = 1
AND     busi_table_cou > 0
;

SELECT  新年签
        ,COUNT(1) AS cnt
FROM    alg_prd_dev.2023_annual_1231
GROUP BY 新年签
ORDER BY 新年签
;


DROP TABLE IF EXISTS alg_prd_dev.2023_annual_1231 ;

CREATE TABLE alg_prd_dev.2023_annual_1231 AS WITH pos_tb AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds BETWEEN 20221231 AND 20240101 AND TO_CHAR(busi_date,'yyyy') = '2023' AND mbr_id IS NOT NULL AND mbr_id != '' AND store_type = '大陆' AND pay_status = 2 AND sales_mode = 1 AND busi_table_cou > 0
)    -- 会员id	注册时间	第多少位会员	陪伴天数	
-- 消费次数（仅堂食）	消费金额（实收）	全国排名	省份排名	城市排名	全国打败比例	累计实付金额	平均就餐人数	消费省份数	
-- 海底捞有门店的省份数	有门店省份占比	消费城市数	消费门店数	
-- 最多消费门店名	最高一次消费金额	最晚消费时间	最晚消费时间段	
-- 消费时间段内的消费次数	情人节、520、七夕均消费会员数	会员生日消费人数	--是否生日消费	
-- 第一季度最爱菜品	第二季度最爱菜品	第三季度最爱菜品	第四季度最爱菜品	全年最爱菜品	全年最爱菜品的消费次数	新品尝鲜过的top5	
-- 新年签	平均账单金额
SELECT  pos.mbr_id 会员ID
        ,dim_mbr.reg_time 注册时间
        ,dim_mbr.reg_rank 第多少位会员
        ,dim_mbr.diff_days 陪伴天数
        ,pos.pos_num 2023年消费次数_仅堂食
        ,pos.sum_bill_money 消费金额_实收
        ,country_name_rk.country_name_rk 全国排名
        ,province_name_rk.province_name 省份
        ,province_name_rk.province_name_rk 省份排名
        ,city_name_rk.city_name 城市
        ,city_name_rk.city_name_rk 城市排名
        ,country_name_rk.rk_rate 全国打败比例
        ,total_receipt_amt 累计实付金额
        ,ROUND(pos.avg_person,0) 平均就餐人数
        ,pos.bill_city_num 消费省份数
        ,hdl_province_num 海底捞有门店的省份数
        ,pos.bill_city_num / hdl_province_num 有门店省份占比
        ,pos.bill_city_num 消费城市数
        ,pos.bill_store_num 消费门店数
        ,most_tb.most_store_name 最多消费门店名
        ,pos.max_bill_money 最高一次消费金额
        ,last_comsume_time.latest_bill_time 最晚消费时间
        ,last_comsume_time.bill_time_range 最晚消费时间段
        ,last_comsume_time.bill_time_num 消费时间段内的消费次数
        ,情人节_520_七夕均消费会员数
        ,会员生日消费人数
        ,most_tb.Q1_most_dish_name 第一季度最爱菜品
        ,most_tb.Q2_most_dish_name 第二季度最爱菜品
        ,most_tb.Q3_most_dish_name 第三季度最爱菜品
        ,most_tb.Q4_most_dish_name 第四季度最爱菜品
        ,most_tb.most_dish_name 全年最爱菜品
        ,most_tb.most_dish_num 全年最爱菜品的消费次数
        ,most_tb.top5 新品尝鲜过的top5
        ,CAST (( NVL(SUBSTR(pos.mbr_id,-1),0) % 5 ) + 1 AS INT) 新年签
        ,pos.sum_bill_money / pos.pos_num 平均账单金额
FROM    (
            SELECT  'A' AS id
                    ,t1.mbr_id
                    ,COUNT(DISTINCT pos_id) AS pos_num
                    ,SUM(actual_bill_money) AS sum_bill_money
                    ,MAX(actual_bill_money) AS max_bill_money
                    ,SUM(t4.quantity) / COUNT(DISTINCT pos_id) AS avg_person
                    ,COUNT(DISTINCT t2.province_name) AS bill_province_num
                    ,COUNT(DISTINCT t2.city_name) AS bill_city_num
                    ,COUNT(DISTINCT t2.store_code) AS bill_store_num
                    ,CONCAT_WS(',',COLLECT_SET(t2.city_name)) AS city_name_array
                    ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230214,'Y',NULL)) 情人节是否消费
                    ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230520,'Y',NULL)) 520是否消费
                    ,MAX(IF(TO_CHAR(bill_time,'yyyymmdd') = 20230822,'Y',NULL)) 七夕是否消费
                    ,MAX(
                        IF(
                            TO_CHAR(bill_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd')
                            ,'Y'
                            ,NULL
                        )
                    ) 生日是否消费
            FROM    pos_tb t1
            LEFT JOIN (
                          SELECT  mbr_id
                                  ,birthday_solar
                          FROM    cmdm.dim_mbr_basic
                          WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                          AND     mbr_status_code = 0    -- AND     mbr_level_code IN (2,3,4)
                      ) t2
            ON      t1.mbr_id = t2.mbr_id LEFT
            JOIN    (
                        SELECT  store_code
                                ,city_name
                                ,province_name
                        FROM    cmdm.dim_pub_store_basic
                        WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                    ) t2
            ON      t1.store_code = t2.store_code
            LEFT JOIN (
                          SELECT  pos_id pos_id_1
                                  ,SUM(quantity) quantity
                          FROM    edw_prd.dwd_trd_order_di
                          WHERE   ds >= '20221231'
                          and     ( is_combo_detail IS NULL OR is_combo_detail = 'N' )    --剔除套餐明细数据
                          AND     dish_type IN ('1','3')
                          AND     NVL(dish_abnormal_status,'') NOT IN ('retreat','freeCharge','gift')
                          AND     dish_name LIKE '%小料%'
                          GROUP BY pos_id
                      ) t4
            ON      t1.pos_id = t4.pos_id_1
            GROUP BY t1.mbr_id
        ) pos
LEFT JOIN wl_1123_most_tb most_tb
ON      pos.mbr_id = most_tb.mbr_id LEFT
JOIN    (
            SELECT  mbr_id
                    ,mbr_mobile
                    ,mbr_level_name
                    ,app_pnp_name
                    ,reg_time
                    ,ROW_NUMBER() OVER (ORDER BY reg_time ASC ) AS reg_rank
                    ,DATEDIFF(TO_DATE('20231231','yyyymmdd'),reg_time) AS diff_days
            FROM    (
                        SELECT  t1.mbr_id
                                ,mbr_mobile
                                ,mbr_level_name
                                ,app_pnp_name
                                ,NVL(reg_time,create_time) AS reg_time
                        FROM    cmdm.dim_mbr_basic t1
                        WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                        AND     mbr_status_code = 0    --AND     reg_time IS NOT NULL
                    ) t
        ) dim_mbr
ON      pos.mbr_id = dim_mbr.mbr_id
LEFT JOIN (
              SELECT  mbr_id
                      ,belong_province_name
                      ,belong_city_name
              FROM    edw_prd.dws_mbr_belong_df
              WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
          ) mbr_belong
ON      pos.mbr_id = mbr_belong.mbr_id LEFT
JOIN    (
            SELECT  mbr_id
                    ,country_name_rk
                    ,rk_rate
            FROM    wl_rk_20231123_tmp
            WHERE   rk_type = '全国'
        ) country_name_rk
ON      pos.mbr_id = country_name_rk.mbr_id
LEFT JOIN (
              SELECT  mbr_id
                      ,province_name
                      ,province_name_rk
              FROM    (
                          SELECT  mbr_id
                                  ,country_name province_name
                                  ,country_name_rk province_name_rk
                                  ,rk_rate
                                  ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY country_name_rk ASC ) rk1
                          FROM    wl_rk_20231123_tmp
                          WHERE   rk_type = '省份'
                      ) t
              WHERE   rk1 = 1
          ) province_name_rk
ON      pos.mbr_id = province_name_rk.mbr_id LEFT
JOIN    (
            SELECT  mbr_id
                    ,city_name
                    ,city_name_rk
            FROM    (
                        SELECT  mbr_id
                                ,country_name city_name
                                ,country_name_rk city_name_rk
                                ,rk_rate
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY country_name_rk ASC ) rk1
                        FROM    wl_rk_20231123_tmp
                        WHERE   rk_type = '城市'
                    ) t
            WHERE   rk1 = 1
        ) city_name_rk
ON      pos.mbr_id = city_name_rk.mbr_id
LEFT JOIN (
              SELECT  customer_key AS mbr_id
                      ,SUM(receipt_amt) AS total_receipt_amt
              FROM    udi.ods_trade_order_main_di
              WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
              GROUP BY customer_key
          ) total_receipt_amt
ON      pos.mbr_id = total_receipt_amt.mbr_id LEFT
JOIN    (
            -- 海底捞有门店的省份数
            SELECT  'A' id
                    ,COUNT(DISTINCT province_name) hdl_province_num
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND     store_status_name = '营业'
            AND     country_name = '中国'
        ) hdl_province_num
ON      pos.id = hdl_province_num.id
LEFT JOIN (
              SELECT  t1.mbr_id
                      ,t1.bill_time_range
                      ,t1.latest_bill_time
                      ,t2.bill_time_num
              FROM    (
                          SELECT  mbr_id
                                  ,CASE    WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359' OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00'
                                           WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30' 
                                           ELSE NULL 
                                   END AS bill_time_range
                                  ,bill_time AS latest_bill_time
                          FROM    (
                                      SELECT  mbr_id
                                              ,bill_time
                                              ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmiss') DESC ) AS rn1
                                      FROM    pos_tb
                                  ) t
                          WHERE   rn1 = 1
                      ) t1 INNER
              JOIN    (
                          SELECT  mbr_id
                                  ,CASE    WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359' OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00'
                                           WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30' 
                                           ELSE NULL 
                                   END AS bill_time_range
                                  ,COUNT(DISTINCT pos_id) bill_time_num
                          FROM    pos_tb
                          GROUP BY mbr_id
                                   ,CASE    WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359' OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00'
                                            WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30' 
                                            ELSE NULL 
                                    END
                      ) t2
              ON      t1.mbr_id = t2.mbr_id
              AND     t1.bill_time_range = t2.bill_time_range
          ) last_comsume_time
ON      pos.mbr_id = last_comsume_time.mbr_id
;








