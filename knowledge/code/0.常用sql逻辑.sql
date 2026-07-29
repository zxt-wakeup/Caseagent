-- substring
select SUBSTR('0100000051171413',-1);


-- 函数
-- 日期计算
SELECT  TO_CHAR(DATE_ADD(TO_DATE('${bizdate}','yyyymmdd'),-365),'yyyymmdd')
;

SELECT  CURRENT_TIMESTAMP()
;

-- 2023-08-17 09:43:06.001
SELECT  GETDATE()
;

-- 2023-08-17 09:46:27UNIX_TIMESTAMP()
-- SELECT  UNIX_TIMESTAMP('2023-08-01')
;

SELECT  DATEDIFF(GETDATE(),TO_DATE('20230801','yyyymmdd'),'dd')
;

-- 16
SELECT  DATEDIFF(GETDATE(),TO_TIMESTAMP('20230801','yyyymmdd'),'dd')
;

-- 增加字段
ALTER TABLE udi_dev.ads_mbr_login_detail_di ADD COLUMNS (mbr_level_code STRING COMMENT '会员等级ID',mbr_level_name STRING COMMENT '会员等级名',belong_mbr_num STRING COMMENT '归属门店会员数')
;

ALTER TABLE udi.ads_mbr_login_detail_di ADD COLUMNS (mbr_level_code STRING COMMENT '会员等级ID',mbr_level_name STRING COMMENT '会员等级名',belong_mbr_num STRING COMMENT '归属门店会员数')
;

-- 常用表关联
CREATE TABLE alg_prd_dev.tucaodahui_result_tmp_20230809
LIFECYCLE 30 AS
SELECT  pos_1.mbr_id
        ,mbr.mbr_mobile 会员手机号
        ,mbr_name 会员称呼
        ,mbr_score.cur_growth 当前成长值
        ,annual_pos.bill_nums 本年度交易桌数
        ,annual_pos.actual_bill_money_sum 本年度实付总额
        ,annual_pos.account_money_sum 本年度应付总额
        ,most_bill_store 本年度消费次数最多的门店
        ,reg_days 注册总天数
        ,heihai_days 成为黑海的总天数
        ,mbr_summary.dinner_num_td 总桌数
        ,mbr_summary.actual_amt_td 总金额
        ,belong.belong_store_name 归属门店
FROM    (
            SELECT  DISTINCT t1.mbr_id
                    ,mbr_name
                    ,mbr_mobile
                    ,mbr_level_code
                    ,mbr_sex_name
                    ,heihai_days
                    ,DATEDIFF(TO_DATE('20230803','yyyymmdd'),reg_time) AS reg_days
            FROM    cmdm.dim_mbr_basic t1
            INNER JOIN  (
                            SELECT  mbr_id
                                    ,heihai_days
                            FROM    alg_prd_dev.heihai_days_tmp_20230809
                            WHERE   heihai_days >= 730
                        ) t2
            ON      t1.mbr_id = t2.mbr_id
            WHERE   ds = '20230803'
            AND     DATEDIFF(TO_DATE('20230803','yyyymmdd'),reg_time) >= 1095
            AND     mbr_level_code = 4
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,store_name AS most_bill_store
                FROM    (
                            SELECT  mbr_id
                                    ,store_name
                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_nums DESC ) rk1
                            FROM    alg_prd_dev.annual_store_bill_nums_tmp_20230809
                            WHERE   bill_nums >= 7
                        ) t
                WHERE   rk1 = 1
            ) pos_1
ON      mbr.mbr_id = pos_1.mbr_id
INNER JOIN  (
                SELECT  DISTINCT mbr_id
                        ,dinner_num_td
                        ,table_num_td
                        ,actual_amt_td
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = '20230803' -- AND     mbr_level_code = 4
                AND     dinner_num_td >= 40
            ) mbr_summary
ON      mbr.mbr_id = mbr_summary.mbr_id
INNER JOIN  (
                SELECT  DISTINCT mbr_id
                        ,belong_store_name
                        ,belong_store_code
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '20230803' -- AND     mbr_level_code = 4
            ) belong
ON      mbr.mbr_id = belong.mbr_id
INNER JOIN  (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,cur_growth
                FROM    edw_prd.dws_mbr_score_growth_df
                WHERE   ds IN ('20230803') -- AND     mbr_level_code = 4
            ) mbr_score
ON      mbr.mbr_id = mbr_score.mbr_id
INNER JOIN  (
                SELECT  mbr_id
                        ,COUNT(DISTINCT pos_id) AS bill_nums
                        ,SUM(actual_bill_money) AS actual_bill_money_sum
                        ,SUM(account_money) AS account_money_sum
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds BETWEEN '20230101' AND '20230803'
                AND     pay_status = '2'
                AND     store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
                AND     sales_mode = 1 -- '堂吃'
                AND     is_empl_dining = 0 -- 非员工餐
                AND     busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
                GROUP BY mbr_id
            ) annual_pos
ON      mbr.mbr_id = annual_pos.mbr_id
;

-- 订单表
SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN '20230712' AND '20230711'
AND     pay_status = '2'
AND     store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
AND     sales_mode = 1 -- '堂吃'
AND     is_empl_dining = 0 -- 非员工餐
AND     busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
;

-- 测试30家门店6.17~7.16（30天数据）			
-- 门店名称	门店营业桌数	消费会员数	消费会员桌数
-- 翻台率（考核）
-- 新消费会员人数	新消费会员桌数	新消费会员订单实收金额
-- 老消费会员人数	老消费会员桌数	老消费会员订单实收金额
SELECT  pos.store_name 门店名称
        ,SUM(busi_table_cou) 门店营业桌数
        ,COUNT(DISTINCT pos.mbr_id) 消费会员数
        ,SUM(IF(pos.mbr_id IS NOT NULL,busi_table_cou,0)) 消费会员桌数
        ,assess.buss_table_rate 翻台率
        ,COUNT(DISTINCT IF(mbr_label = 'new',pos.mbr_id,NULL)) 新消费会员人数
        ,SUM(
            IF(pos.mbr_id IS NOT NULL AND mbr_label = 'new',busi_table_cou,0)
        ) 新消费会员桌数
        ,SUM(IF(mbr_label = 'new',pos.actual_bill_money,0)) 新消费会员订单实收金额
        ,COUNT(DISTINCT 
              IF(mbr_label = 'old' OR mbr_bill.mbr_id IS NULL,pos.mbr_id,NULL)
        ) 老消费会员人数
        ,SUM(
            IF(pos.mbr_id IS NOT NULL AND (mbr_label = 'old' OR mbr_bill.mbr_id IS NULL),busi_table_cou,0)
        ) 老消费会员桌数
        ,SUM(IF(mbr_label = 'old',pos.actual_bill_money,0)) 老消费会员订单实收金额
FROM    (
            SELECT  mbr_id
                    ,pos_id
                    ,store_name
                    ,busi_table_cou
                    ,actual_bill_money
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN 20230617 AND 20230716
            AND     pay_status = 2
            AND     store_type = '大陆'
            AND     store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
        ) pos
LEFT JOIN   (
                SELECT  mbr_id
                        ,CASE   WHEN DATEDIFF(first_bill_time,TO_DATE('20230101','yyyymmdd'),'dd') >= 0 THEN 'new'
                                ELSE 'old'
                        END mbr_label
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = 20230816
            ) mbr_bill
ON      pos.mbr_id = mbr_bill.mbr_id
INNER JOIN  (
                SELECT  store_name
                        ,SUM(buss_table_assess) / SUM(tabs_num_mainland) buss_table_rate
                FROM    uds.ads_trd_assess_daily_report_mi
                WHERE   ms IN ('202307','202306')
                AND     adb_time BETWEEN 20230617 AND 20230716
                GROUP BY store_name
            ) assess
ON      pos.store_name = assess.store_name
GROUP BY pos.store_name
         ,buss_table_rate
;

-- 复杂逻辑
-- Hive如何实现 count(distinct ) over (partition by )
-- 1.赵春玲
WITH t AS 
(
    SELECT  mbr_id
            ,ds
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds ) AS rn
    FROM    edw_prd.dwd_trd_pos_bill_di --账单表
    WHERE   ds BETWEEN '20230801' AND '20230810'
    AND     store_name = '北京四十五店'
    AND     mbr_id IS NOT NULL
)
SELECT  ds
        ,SUM(user) OVER (ORDER BY ds ) AS total_user
FROM    (
            SELECT  ds
                    ,SUM(rn) AS user
            FROM    t
            WHERE   rn = 1
            GROUP BY ds
        ) AS t1
ORDER BY ds
;

-- 2.csdn
SELECT  *
FROM    (
            SELECT  store_name
                    ,ds
                    ,cnt
                    ,ROW_NUMBER() OVER (PARTITION BY store_name,ds ORDER BY cnt DESC ) AS rk
            FROM    (
                        SELECT  store_name
                                ,ds
                                ,SIZE(
                                     COLLECT_SET(mbr_id) OVER (PARTITION BY store_name ORDER BY ds ASC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW )
                                ) cnt
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN '20230801' AND '20230810'
                        AND     pay_status = '2'
                        AND     store_name = '北京四十五店'
                    ) temp
        ) tb
WHERE   rk = 1
;

SELECT  DISTINCT parent_discount_type
        ,child_discount_type
FROM    uds_dev.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
;

SELECT  DISTINCT parent_discount_type
        ,child_discount_type
FROM    uds.ads_mbr_discount_money_detail_mi
WHERE   ms = 202309
;

SELECT  table_bill_id
        ,dealid
        ,CASE   WHEN dealtype = '1' THEN '套餐券'
                WHEN dealtype = '2' THEN '代金券'
                WHEN dealtype = '3' THEN '券包券'
        END AS person_activity_type -- 自定义活动类型
        ,SUM(couponamount - couponbuyprice) reduce_money -- 优惠金额
FROM    (
            SELECT  table_bill_id
                    ,dealid
                    ,dealtype
                    ,couponamount
                    ,couponbuyprice
                    ,count() OVER (PARTITION BY table_bill_id ORDER BY ds DESC ) AS rk1
            FROM    udi_dev.ods_pos_pro_pay_detail_df_mid
            WHERE   ds > 0
        ) t
WHERE   rk1 = 1
GROUP BY table_bill_id
         ,dealid
         ,CASE   WHEN dealtype = '1' THEN '套餐券'
                 WHEN dealtype = '2' THEN '代金券'
                 WHEN dealtype = '3' THEN '券包券'
         END
;

CREATE TABLE alg_prd_dev.dongguan_tmp_0811
LIFECYCLE 10 AS
WITH store AS 
(
    SELECT  DISTINCT store_code
            ,province_name
            ,city_name
    FROM    cmdm.dim_pub_store_basic
    WHERE   ds = '${bizdate}'
    AND     city_name = '东莞市'
)SELECT  pos.mbr_id
        ,mbr_mobile
        ,mbr_level_name
        ,age
        ,CASE   WHEN mbr_cdp.mbr_id IS NOT NULL
                    AND pos_1.pos_num >= 1 THEN '大学生'
                WHEN mbr.mbr_level_code IN (1,2)
                    AND age BETWEEN 18 AND 40
                    AND pos_1.pos_num >= 1 THEN '上班族和家庭消费者'
                WHEN mbr.mbr_level_code IN (3,4)
                    AND age BETWEEN 18 AND 40
                    AND pos.pos_num <= 6 THEN 'other'
        END mbr_type
FROM    (
            SELECT  mbr_id
                    ,COUNT(DISTINCT pos_id) pos_num
            FROM    edw_prd.dwd_trd_pos_bill_di pos
            INNER JOIN store
            ON      pos.store_code = store.store_code
            WHERE   SUBSTR(ds,1,6) BETWEEN 202107 AND 202307
            AND     pay_status = 2
            AND     sales_mode = 1
            AND     busi_table_cou > 0
            GROUP BY mbr_id
        ) pos
LEFT JOIN   (
                SELECT  mbr_id
                        ,COUNT(DISTINCT pos_id) pos_num
                FROM    edw_prd.dwd_trd_pos_bill_di pos
                INNER JOIN store
                ON      pos.store_code = store.store_code
                WHERE   SUBSTR(ds,1,6) BETWEEN 202301 AND 202307
                AND     pay_status = 2
                AND     sales_mode = 1
                AND     busi_table_cou > 0
                GROUP BY mbr_id
            ) pos_1
ON      pos.mbr_id = pos_1.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                FROM    uds.ads_cdp_mbr_basic_df
                WHERE   ds = '${bizdate}'
                AND     is_stu = '是'
            ) mbr_cdp
ON      pos.mbr_id = mbr_cdp.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                        ,mbr_mobile
                        ,mbr_level_code
                        ,mbr_level_name
                        ,(
                                    2023 - SUBSTR(birthday_solar,1,4)
                        ) AS age
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
                AND     mbr_status_code = 0
            ) mbr
ON      pos.mbr_id = mbr.mbr_id
;

