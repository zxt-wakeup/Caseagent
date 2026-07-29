-- 成为黑海总天数（注册之日至2023年8.3日
-- 1. 注册之日起至今超过3年及以上，当前身份为黑海用户，且处于黑海等级的时间不低于两年（大于等于730天）；
CREATE TABLE alg_prd_dev.heihai_days_tmp_20230809 LIFECYCLE 30 AS
SELECT  mbr_id
        ,COUNT(DISTINCT ds) AS heihai_days
FROM    cmdm.dim_mbr_basic
WHERE   ds > 0
AND     mbr_level_code = 4
AND     mbr_status_code = 0
GROUP BY mbr_id
;
-- 一共76w

SELECT  COUNT(DISTINCT mbr_id)
FROM    alg_prd_dev.heihai_days_tmp_20230809
WHERE   heihai_days >= 730
;

SELECT  *
FROM    alg_prd_dev.heihai_days_tmp_20230809
LIMIT   100
;
-- SELECT  COUNT(DISTINCT mbr_id)
-- FROM    cmdm.dim_mbr_basic
-- WHERE   ds = '${bizdate}'
-- AND     mbr_level_code = 4
-- AND     mbr_status_code = 0
-- ;
-- 171419 最新的黑海只有17w
-- 3. 本年度（2023年1月1日至今）在任意单门店消费次数大于等于7次。

DROP TABLE alg_prd_dev.annual_store_bill_nums_tmp_20230809 ;

CREATE TABLE alg_prd_dev.annual_store_bill_nums_tmp_20230809 LIFECYCLE 30 AS
SELECT  mbr_id
        ,store_code
        ,store_name
        ,COUNT(DISTINCT pos_id) AS bill_nums
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN '20230101'
AND     '20230803'
AND     pay_status = '2'
AND     store_type = '大陆'    -- AND (mbr_id IS NOT NULL OR mbr_id != '')
AND     sales_mode = 1    -- '堂吃'
AND     is_empl_dining = 0    -- 非员工餐
AND     busi_table_cou > 0    -- 桌数大于0，也就是下了锅底的订单
GROUP BY mbr_id
         ,store_code
         ,store_name    -- HAVING  bill_nums >= 7
ORDER BY mbr_id
         ,store_code
         ,store_name
         ,bill_nums DESC
;

SELECT  *
FROM    alg_prd_dev.annual_store_bill_nums_tmp_20230809 t
WHERE   mbr_id IS NOT NULL
LIMIT   100
;

SELECT  t2.mbr_id
        ,t2.会员手机号
        ,t2.会员称呼
        ,t1.store_name
        ,t1.bill_nums
FROM    alg_prd_dev.annual_store_bill_nums_tmp_20230809 t1
INNER JOIN tucaodahui_result_tmp_20230809 t2
ON      t1.mbr_id = t2.mbr_id
ORDER BY t2.mbr_id,t2.会员手机号,t2.会员称呼,t1.store_name,t1.bill_nums DESC
;
-- result

DROP TABLE alg_prd_dev.tucaodahui_result_tmp_20230809 ;

CREATE TABLE alg_prd_dev.tucaodahui_result_tmp_20230809 LIFECYCLE 30 AS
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
            FROM    cmdm.dim_mbr_basic t1 INNER
            JOIN    (
                        SELECT  mbr_id
                                ,heihai_days
                        FROM    alg_prd_dev.heihai_days_tmp_20230809
                        WHERE   heihai_days >= 730
                    ) t2
            ON      t1.mbr_id = t2.mbr_id
            WHERE   ds = '20230803'
            AND     DATEDIFF(TO_DATE('20230803','yyyymmdd'),reg_time) >= 1095
            AND     mbr_level_code = 4
        ) mbr INNER
JOIN    (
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
INNER JOIN (
               SELECT  DISTINCT mbr_id
                       ,dinner_num_td
                       ,table_num_td
                       ,actual_amt_td
               FROM    edw_prd.dws_mbr_bill_df
               WHERE   ds = '20230803'    -- AND     mbr_level_code = 4
               AND     dinner_num_td >= 40
           ) mbr_summary
ON      mbr.mbr_id = mbr_summary.mbr_id INNER
JOIN    (
            SELECT  DISTINCT mbr_id
                    ,belong_store_name
                    ,belong_store_code
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '20230803'    -- AND     mbr_level_code = 4
        ) belong
ON      mbr.mbr_id = belong.mbr_id
INNER JOIN (
               SELECT  DISTINCT ds
                       ,mbr_id
                       ,cur_growth
               FROM    edw_prd.dws_mbr_score_growth_df
               WHERE   ds IN ('20230803')    -- AND     mbr_level_code = 4
           ) mbr_score
ON      mbr.mbr_id = mbr_score.mbr_id INNER
JOIN    (
            SELECT  mbr_id
                    ,COUNT(DISTINCT pos_id) AS bill_nums
                    ,SUM(actual_bill_money) AS actual_bill_money_sum
                    ,SUM(account_money) AS account_money_sum
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN '20230101'
            AND     '20230803'
            AND     pay_status = '2'
            AND     store_type = '大陆'    -- AND (mbr_id IS NOT NULL OR mbr_id != '')
            AND     sales_mode = 1    -- '堂吃'
            AND     is_empl_dining = 0    -- 非员工餐
            AND     busi_table_cou > 0    -- 桌数大于0，也就是下了锅底的订单
            GROUP BY mbr_id
        ) annual_pos
ON      mbr.mbr_id = annual_pos.mbr_id
;

SELECT  *
FROM    alg_prd_dev.tucaodahui_result_tmp_20230809
;

SELECT  count(*)
FROM    alg_prd_dev.tucaodahui_result_tmp_20230809
;




