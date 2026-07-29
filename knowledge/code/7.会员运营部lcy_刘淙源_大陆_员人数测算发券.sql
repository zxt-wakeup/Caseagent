-- 会员数据需求：
-- 近3个月/6个月有门店消费行为的会员人数。
-- 剔除7月，8月，9月捞币过期会员【每月1日执行清零会员】
-- 按照可用捞币余额：400—800捞币以上，801—1199捞币，1200捞币以上三个阶段调取会员数量。
-- 会员等级不限
-- 后续根据会员数量业务筛选，导出相应条件的会员明细，发送短信触达会员
-- 需求收益
-- 预估触达会员数量300w，按照当前短信转化率，预估能带来销售180w+
DROP TABLE IF EXISTS lzy_mbr_score_0904
;

CREATE TABLE lzy_mbr_score_0904
LIFECYCLE 1 AS
SELECT  mbr_bill.time_range
        ,belong.belong_store_name AS 会员归属门店
        ,mbr.mbr_id AS 会员ID
        ,mbr.mbr_level_name AS 当前会员等级
        ,CAST(mbr.mbr_mobile AS STRING) AS 手机号
        ,mbr.mbr_name AS 姓名
        ,score.cur_growth AS 当前成长值
        ,score.overdue_growth_next1m AS 即将过期成长值
        ,score.valid_growth 有效成长值
        ,score.score_type 可用捞币余额区间
        ,mbr_bill.last_bill_time AS 最近一次消费时间
        ,mbr_bill.last_store AS 最近一次消费门店
        ,mbr_bill.actual_amt_td AS 最近一次消费金额
FROM    (
            SELECT  mbr_id
                    ,last_store
                    ,last_bill_time
                    ,actual_amt_td
                    ,'近3个月' AS time_range
            FROM    edw_prd.dws_mbr_bill_df
            WHERE   ds = '20230901'
            AND     DATEDIFF(TO_DATE('20230901','yyyymmdd'),last_bill_time,'dd') <= 90
            UNION ALL
            SELECT  mbr_id
                    ,last_store
                    ,last_bill_time
                    ,actual_amt_td
                    ,'近6个月' AS time_range
            FROM    edw_prd.dws_mbr_bill_df
            WHERE   ds = '20230901'
            AND     DATEDIFF(TO_DATE('20230901','yyyymmdd'),last_bill_time,'dd') <= 180
        ) mbr_bill
INNER JOIN  (
                SELECT  mbr_id
                        ,cur_growth
                        ,overdue_growth_next1m -- 当前成长值
                        ,(
                                    cur_growth - overdue_growth_next1m
                        ) AS valid_growth -- 即将过期成长值
                        ,CASE   WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 1200 THEN '1200捞币以上'
                                WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 801 THEN '801—1199捞币'
                                WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 400 THEN '400—800捞币以上'
                        END score_type
                FROM    edw_prd.dws_mbr_score_growth_df
                WHERE   ds = '20230901'
            ) score
ON      mbr_bill.mbr_id = score.mbr_id
INNER JOIN  (
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,mbr_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
                AND     mbr_status_code = '0'
            ) mbr
ON      mbr_bill.mbr_id = mbr.mbr_id
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
            ) belong
ON      mbr.mbr_id = belong.mbr_id
;

SELECT  *
FROM    lzy_mbr_score_0904
LIMIT   1000
;

-- 50383699
SELECT  COUNT(1)
FROM    lzy_mbr_score_0904
;

SELECT  time_range
        ,可用捞币余额区间
        ,COUNT(DISTINCT 会员id)
FROM    lzy_mbr_score_0904
GROUP BY time_range
         ,可用捞币余额区间
;

-- 汇总
SELECT  time_range
        ,score_type
        ,COUNT(DISTINCT mbr_bill.mbr_id)
FROM    (
            SELECT  mbr_id
                    ,last_store
                    ,last_bill_time
                    ,actual_amt_td
                    ,'近3个月' AS time_range
            FROM    edw_prd.dws_mbr_bill_df
            WHERE   ds = '20230901'
            AND     DATEDIFF(TO_DATE('20230901','yyyymmdd'),last_bill_time,'dd') <= 90
            UNION ALL
            SELECT  mbr_id
                    ,last_store
                    ,last_bill_time
                    ,actual_amt_td
                    ,'近6个月' AS time_range
            FROM    edw_prd.dws_mbr_bill_df
            WHERE   ds = '20230901'
            AND     DATEDIFF(TO_DATE('20230901','yyyymmdd'),last_bill_time,'dd') <= 180
        ) mbr_bill
INNER JOIN  (
                SELECT  mbr_id
                        ,cur_growth -- 当前成长值
                        ,overdue_growth_next1m -- 即将过期成长值
                        ,(
                                    cur_growth - overdue_growth_next1m
                        ) AS valid_growth
                        ,CASE   WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 1200 THEN '1200捞币以上'
                                WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 801 THEN '801—1199捞币'
                                WHEN (
                                            cur_growth - overdue_growth_next1m
                                ) >= 400 THEN '400—800捞币以上'
                        END score_type
                FROM    edw_prd.dws_mbr_score_growth_df
                WHERE   ds = '20230901'
            ) score
ON      mbr_bill.mbr_id = score.mbr_id -- 剔除7月，8月，9月捞币过期会员【每月1日执行清零会员】
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                FROM    edw_prd.dws_mbr_score_growth_df
                WHERE   ds IN ('20230630','20230731','20230831')
                AND     overdue_growth_next1m > 0
            ) expire_score_mbr
ON      mbr_bill.mbr_id = expire_score_mbr.mbr_id
WHERE   expire_score_mbr.mbr_id IS NULL
GROUP BY time_range
         ,score_type
;


SELECT  COUNT(DISTINCT mbr_id)
FROM    edw_prd.dws_mbr_score_growth_df
WHERE   ds IN ('20230630','20230731','20230831')
AND     overdue_growth_next1m > 0
;