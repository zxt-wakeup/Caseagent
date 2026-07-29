--odps sql 
--********************************************************************--
--创建时间:2023-09-27 15:17:22
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

-- 会员手机号	会员ID	会员等级	会员昵称	会员归属省份	会员归属城市	会员注册时间	
-- 海底捞第多少位注册会员	注册距离2023年12月31日多少天	2023年消费次数	累计消费金额（实付）	
-- 优惠券使用张数	优惠总金额	最高一次消费金额	最多人吃饭的一天	就餐平均人数	最晚一次消费时间（到时分秒）	
-- 情人节是否消费（2.14）	520是否消费	七夕是否消费	端午是否消费	中秋是否消费	春节是否消费	生日是否消费	
-- 美甲次数	参与洗头项目时间	消费城市数	消费城市名	消费最多门店	会员点击最多菜品名称	会员点击最多菜品名称数量
DROP TABLE IF EXISTS alg_prd_dev.hyl_2023_annual_0927
;

CREATE TABLE alg_prd_dev.hyl_2023_annual_0927
LIFECYCLE 1 AS
SELECT  dim_mbr.mbr_mobile 会员手机号
        ,pos.mbr_id 会员ID
        ,dim_mbr.mbr_level_name 会员等级
        ,dim_mbr.app_pnp_name 会员昵称
        ,mbr_belong.belong_province_name 会员归属省份
        ,mbr_belong.belong_city_name 会员归属城市
        ,dim_mbr.reg_time 会员注册时间
        ,dim_mbr.reg_rank 海底捞第多少位注册会员
        ,dim_mbr.diff_days 注册距离2023年12月31日多少天
        ,pos.pos_num 2023年消费次数
        ,pos.sum_bill_money 累计消费金额_实付
        ,pos.优惠券使用张数
        ,pos.优惠总金额
        ,pos.max_bill_money 最高一次消费金额
        ,most_tb.most_person_ds 最多人吃饭的一天
        ,pos.avg_person 就餐平均人数
        ,most_tb.latest_bill_time 最晚一次消费时间_到时分秒
        ,pos.情人节是否消费
        ,pos.520是否消费
        ,pos.七夕是否消费
        ,pos.端午是否消费
        ,'' 中秋是否消费
        ,pos.生日是否消费
        ,meijia.total_paihao_number 美甲次数
        ,verifi_time_total 参与洗头项目时间
        ,pos.bill_city_num 消费城市数
        ,pos.city_name_array 消费城市名
        ,most_tb.most_store_name 消费最多门店
        ,most_tb.most_dish_name 会员点击最多菜品名称
        ,most_tb.most_dish_num 会员点击最多菜品名称数量
FROM    (
            SELECT  t1.mbr_id
                    ,COUNT(DISTINCT pos_id) AS pos_num
                    ,SUM(actual_bill_money) AS sum_bill_money
                    ,MAX(actual_bill_money) AS max_bill_money
                    ,AVG(t4.quantity) AS avg_person
                    ,SUM(NVL(coupon_num,0)) AS 优惠券使用张数
                    ,SUM(bill_origin_money - actual_bill_money) AS 优惠总金额
                    ,COUNT(DISTINCT t2.city_name) AS bill_city_num
                    ,CONCAT_WS(',',COLLECT_SET(t2.city_name)) AS city_name_array
                    ,MAX(IF(TO_CHAR(open_time,'yyyymmdd') = 20230214,'Y',NULL)) 情人节是否消费
                    ,MAX(IF(TO_CHAR(open_time,'yyyymmdd') = 20230520,'Y',NULL)) 520是否消费
                    ,MAX(IF(TO_CHAR(open_time,'yyyymmdd') = 20230822,'Y',NULL)) 七夕是否消费
                    ,MAX(
                        IF(TO_CHAR(open_time,'yyyymmdd') BETWEEN 20230622 AND 20230624,'Y',NULL)
                    ) 端午是否消费 -- ,NULL 中秋是否消费
                    ,MAX(
                        IF(TO_CHAR(open_time,'yyyymmdd') BETWEEN 20230121 AND 20230127,'Y',NULL)
                    ) 春节是否消费
                    ,MAX(
                        IF(TO_CHAR(open_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd'),'Y',NULL)
                    ) 生日是否消费
            FROM    edw_prd.dwd_trd_pos_bill_di t1
            INNER JOIN  (
                            SELECT  mbr_id
                                    ,birthday_solar
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                            AND     mbr_status_code = 0
                            AND     mbr_level_code IN (2,3,4)
                        ) t2
            ON      t1.mbr_id = t2.mbr_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,city_name
                            FROM    cmdm.dim_pub_store_basic
                            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                        ) t2
            ON      t1.store_code = t2.store_code
            LEFT JOIN   (
                            SELECT  check_code
                                    ,SIZE(COLLECT_SET(coupon_code)) AS coupon_num
                            FROM    edw_prd.dwd_mbr_new_coupon_record_df
                            WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                            GROUP BY check_code
                        ) t3
            ON      t1.pos_id = t3.check_code
            LEFT JOIN   (
                            SELECT  DISTINCT pos_id pos_id_1
                                    ,quantity
                            FROM    uds_dev.manual_person_cou
                        ) t4
            ON      t1.pos_id = t4.pos_id_1
            WHERE   t1.ds >= 20221231
            AND     TO_CHAR(t1.busi_date,'yyyymmdd') >= 20230101
            AND     t1.mbr_id IS NOT NULL
            AND     t1.mbr_id != ''
            AND     t1.store_type = '大陆'
            AND     t1.pay_status = 2
            AND     t1.sales_mode = 1
            AND     t1.busi_table_cou > 0
            GROUP BY t1.mbr_id
        ) pos
LEFT JOIN   (
                SELECT  t1.mbr_id
                        ,t1.most_person_ds
                        ,t2.latest_bill_time
                        ,t3.most_store_name
                        ,t4.most_dish_name
                        ,t4.most_dish_num
                FROM    (
                            SELECT  mbr_id
                                    ,busi_ds AS most_person_ds
                            FROM    (
                                        SELECT  mbr_id
                                                ,TO_CHAR(busi_date,'yyyymmdd') AS busi_ds
                                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY quantity DESC ) AS rn1
                                        FROM    edw_prd.dwd_trd_pos_bill_di t1
                                        LEFT JOIN   (
                                                        SELECT  DISTINCT pos_id pos_id_1
                                                                ,quantity
                                                        FROM    uds_dev.manual_person_cou
                                                    ) t2
                                        ON      t1.pos_id = t2.pos_id_1
                                        WHERE   ds >= 20221231
                                        AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
                                        AND     mbr_id IS NOT NULL
                                        AND     mbr_id != ''
                                        AND     store_type = '大陆'
                                        AND     pay_status = 2
                                        AND     sales_mode = 1
                                        AND     busi_table_cou > 0
                                    ) t
                            WHERE   rn1 = 1
                        ) t1
                ,       (
                            SELECT  mbr_id
                                    ,open_time AS latest_bill_time
                            FROM    (
                                        SELECT  mbr_id
                                                ,open_time
                                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY TO_CHAR(DATEADD(open_time,16,'hh'),'hhmiss') DESC ) AS rn1
                                        FROM    edw_prd.dwd_trd_pos_bill_di
                                        WHERE   ds >= 20221231
                                        AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
                                        AND     mbr_id IS NOT NULL
                                        AND     mbr_id != ''
                                        AND     store_type = '大陆'
                                        AND     pay_status = 2
                                        AND     sales_mode = 1
                                        AND     busi_table_cou > 0
                                    ) t
                            WHERE   rn1 = 1
                        ) t2
                ,       (
                            SELECT  mbr_id
                                    ,store_name AS most_store_name
                            FROM    (
                                        SELECT  mbr_id
                                                ,store_name
                                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY cnt DESC ) AS rn1
                                        FROM    (
                                                    SELECT  mbr_id
                                                            ,store_name
                                                            ,COUNT(DISTINCT pos_id) AS cnt
                                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                                    WHERE   ds >= 20221231
                                                    AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
                                                    AND     mbr_id IS NOT NULL
                                                    AND     mbr_id != ''
                                                    AND     store_type = '大陆'
                                                    AND     pay_status = 2
                                                    AND     sales_mode = 1
                                                    AND     busi_table_cou > 0
                                                    GROUP BY mbr_id
                                                             ,store_name
                                                ) t
                                    ) t
                            WHERE   rn1 = 1
                        ) t3
                ,       (
                            --会员点击最多菜品名称	会员点击最多菜品名称数量
                            SELECT  mbr_id
                                    ,dish_name AS most_dish_name
                                    ,dish_num AS most_dish_num
                            FROM    (
                                        SELECT  mbr_id
                                                ,dish_full_name dish_name
                                                ,dish_num
                                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY dish_num DESC ) AS rn1
                                        FROM    (
                                                    SELECT  t_pos.mbr_id
                                                            ,t_order.dish_code
                                                            ,t_order.dish_full_name
                                                            ,SUM(quantity) AS dish_num
                                                    FROM    (
                                                                SELECT  *
                                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                                WHERE   ds >= 20221231
                                                                AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
                                                                AND     mbr_id IS NOT NULL
                                                                AND     mbr_id != ''
                                                                AND     store_type = '大陆'
                                                                AND     pay_status = 2
                                                                AND     sales_mode = 1
                                                                AND     busi_table_cou > 0
                                                            ) t_pos
                                                    LEFT JOIN   (
                                                                    SELECT  *
                                                                    FROM    edw_prd.dwd_trd_order_di
                                                                    WHERE   ds >= 20221231
                                                                    AND     dish_type = 1
                                                                    AND     dish_price != 0 --不含锅底，服务员，小料等特殊值
                                                                    AND     !(
                                                                                dish_name LIKE '%小料%'
                                                                                OR      dish_name LIKE '%饮料%'
                                                                                OR      dish_name LIKE '%清水%'
                                                                                OR      dish_name LIKE '%看台%'
                                                                                OR      dish_name LIKE '%免费%'
                                                                    )
                                                                ) t_order
                                                    ON      t_pos.pos_id = t_order.pos_id
                                                    AND     t_pos.ds = t_order.ds
                                                    GROUP BY t_pos.mbr_id
                                                             ,t_order.dish_code --按编码计数
                                                             ,t_order.dish_full_name
                                                ) t
                                    ) t
                            WHERE   rn1 = 1
                        ) t4
                WHERE   t1.mbr_id = t2.mbr_id
                AND     t1.mbr_id = t3.mbr_id
                AND     t1.mbr_id = t4.mbr_id
            ) most_tb
ON      pos.mbr_id = most_tb.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,mbr_mobile
                        ,mbr_level_name
                        ,app_pnp_name
                        ,reg_time
                        ,ROW_NUMBER() OVER (ORDER BY reg_time ASC ) AS reg_rank
                        ,DATEDIFF(TO_DATE('20231231','yyyymmdd'),reg_time) AS diff_days
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic') --AND     mbr_status_code = 0
                AND     reg_time IS NOT NULL
            ) dim_mbr
ON      pos.mbr_id = dim_mbr.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,belong_province_name
                        ,belong_city_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
            ) mbr_belong
ON      pos.mbr_id = mbr_belong.mbr_id
LEFT JOIN   (
                SELECT  mobile_no AS mbr_mobile
                        ,COUNT(id) AS total_paihao_number
                FROM    udi.ods_meijia_pro_manicure_order_df
                WHERE   ds = MAX_PT('udi.ods_meijia_pro_manicure_order_df')
                AND     country = 'BDAF023770000000800000000016E001' --中国
                AND     REPLACE(service_date,'-','') >= '20230101'
                GROUP BY mobile_no
            ) meijia
ON      dim_mbr.mbr_mobile = meijia.mbr_mobile
LEFT JOIN   (
                SELECT  mbr_id
                        ,SORT_ARRAY(COLLECT_SET(CAST(verifi_time AS STRING))) AS verifi_time_total
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     remark LIKE '%洗发券%'
                AND     verifi_time IS NOT NULL
                GROUP BY mbr_id
            ) xitou
ON      dim_mbr.mbr_id = xitou.mbr_id
;

-- result
SELECT  *
FROM    alg_prd_dev.hyl_2023_annual_0927
LIMIT   1000
;

SELECT  COUNT(1)
FROM    alg_prd_dev.hyl_2023_annual_0927
;

-- -- check
-- SELECT  *
-- FROM    edw_prd.dwd_trd_pos_bill_di
-- WHERE   ds >= 20221231
-- AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
-- AND     mbr_id IS NOT NULL
-- AND     mbr_id != ''
-- AND     store_type = '大陆'
-- AND     pay_status = 2
-- AND     sales_mode = 1
-- AND     busi_table_cou > 0
-- AND     mbr_id = '0100000053632872'
-- ;
-- -- 查数
-- SELECT  *
-- FROM    alg_prd_dev.hyl_2023_annual_0927
-- WHERE   会员点击最多菜品名称 IS NULL
-- ;
-- SELECT  *
-- FROM    alg_prd_dev.hyl_2023_annual_0927
-- WHERE   会员注册时间 IS NULL
-- ;
-- SELECT  *
-- FROM    edw_prd.dwd_trd_order_di
-- WHERE   ds >= 20221231
-- AND     dish_type = 1
-- AND     dish_name NOT IN ('自选小料','未使用小料','未使用饮料','自选饮料','清水锅')
-- ;
-- SELECT  DISTINCT pos_id
-- FROM    edw_prd.dwd_trd_pos_bill_di
-- WHERE   ds >= 20221231
-- AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
-- AND     mbr_id IS NOT NULL
-- AND     mbr_id != ''
-- AND     store_type = '大陆'
-- AND     pay_status = 2
-- AND     sales_mode = 1
-- AND     busi_table_cou > 0
-- AND     mbr_id = 'n-50670703711072'
-- ;
-- SELECT  t1.*
-- FROM    (
--             SELECT  *
--             FROM    edw_prd.dwd_trd_order_di
--             WHERE   ds >= 20221231
--             AND     dish_type = 1
--         ) t1
-- INNER JOIN  (
--                 SELECT  DISTINCT pos_id
--                 FROM    edw_prd.dwd_trd_pos_bill_di
--                 WHERE   ds >= 20221231
--                 AND     TO_CHAR(busi_date,'yyyymmdd') >= 20230101
--                 AND     mbr_id IS NOT NULL
--                 AND     mbr_id != ''
--                 AND     store_type = '大陆'
--                 AND     pay_status = 2
--                 AND     sales_mode = 1
--                 AND     busi_table_cou > 0
--                 AND     mbr_id = 'n-50670703711072'
--             ) t2
-- ON      t1.pos_id = t2.pos_id
-- ;
-- 酥酥嫩嫩炸牛奶（半）
-- select REGEXP_REPLACE('燕麦奶冰粉粉（黑糖风味）','\\（.+）','',0);
-- select REGEXP_REPLACE('燕麦奶冰粉粉(黑糖风味)','s/(.+)','',0);
 INSERT OVERWRITE TABLE alg_prd_dev.hyl_2023_annual_0927
SELECT  会员手机号
        ,会员id
        ,会员等级
        ,会员昵称
        ,会员归属省份
        ,会员归属城市
        ,会员注册时间
        ,海底捞第多少位注册会员
        ,注册距离2023年12月31日多少天
        ,2023年消费次数
        ,累计消费金额_实付
        ,优惠券使用张数
        ,优惠总金额
        ,最高一次消费金额
        ,最多人吃饭的一天
        ,就餐平均人数
        ,最晚一次消费时间_到时分秒
        ,情人节是否消费
        ,520是否消费
        ,七夕是否消费
        ,端午是否消费
        ,中秋是否消费
        ,生日是否消费
        ,美甲次数
        ,参与洗头项目时间
        ,消费城市数
        ,消费城市名
        ,消费最多门店
        ,REPLACE(REPLACE(会员点击最多菜品名称,'(个)',''),'（个）','') 会员点击最多菜品名称
        ,会员点击最多菜品名称数量
FROM    alg_prd_dev.hyl_2023_annual_0927
;
