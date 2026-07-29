-- 会员ID	当前会员等级	手机号	姓名	当前成长值	即将过期成长值	"需增加成长值实现保级（1~400之间）"	
-- 最近一次消费时间（年-月-日）	最近一次消费门店	最近一次消费金额（实收金额）	近1年内累计消费门店数
SELECT  belong.belong_store_name AS 会员归属门店
        ,mbr.mbr_id AS 会员ID
        ,mbr.mbr_level_name AS 当前会员等级
        ,mbr.mbr_mobile AS 手机号
        ,mbr.mbr_name AS 姓名
        ,score.cur_growth AS 当前成长值
        ,score.overdue_growth_next1m AS 即将过期成长值
        ,(
                    CASE   WHEN mbr_level_name = '黑海' THEN 12000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            ) -- WHEN mbr_level_name = '金海' THEN 6000 - (
                            --             score.cur_growth - score.overdue_growth_next1m
                            -- )
                            -- WHEN mbr_level_name = '银海' THEN 2000 - (
                            --             score.cur_growth - score.overdue_growth_next1m
                            -- )
                    END
        ) AS 需增加成长值实现保级
        ,bill.bill_time AS 最近一次消费时间
        ,bill.store_name AS 最近一次消费门店
        ,bill.actual_bill_money AS 最近一次消费金额
        ,bill.total_counts AS 近1年内累计消费门店数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_status_code = '0'
            AND     mbr_level_code = 4
        ) mbr -- 7,8月降级
INNER JOIN  (
                SELECT  DISTINCT member_id
                FROM    edw_prd.dws_mbr_member_level_mi
                WHERE   ms = '202308'
                AND     TO_CHAR(lastlvdowndate,'yyyymm') IN ('202308')
                UNION
                SELECT  DISTINCT t1.mbr_id AS member_id
                FROM    (
                            SELECT  mbr_id
                                    ,mbr_level_name
                                    ,mbr_mobile
                                    ,mbr_name
                                    ,mbr_level_code
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = '20230629'
                            AND     mbr_status_code = '0'
                            AND     mbr_level_code IN (1,2,3,4)
                        ) t1
                INNER JOIN  (
                                SELECT  mbr_id
                                        ,mbr_level_name
                                        ,mbr_mobile
                                        ,mbr_name
                                        ,mbr_level_code
                                FROM    cmdm.dim_mbr_basic
                                WHERE   ds = '20230701'
                                AND     mbr_status_code = '0'
                                AND     mbr_level_code IN (1,2,3,4)
                            ) t2
                ON      t1.mbr_id = t2.mbr_id
                WHERE                   -- 黑海降级
(
                            t1.mbr_level_code = 4
                            AND     t2.mbr_level_code IN (1,2,3)
                ) -- 金海降级
                OR      (
                            t1.mbr_level_code = 3
                            AND     t2.mbr_level_code IN (1,2)
                ) -- 银海降级
                OR      (
                            t1.mbr_level_code = 2
                            AND     t2.mbr_level_code IN (1)
                )
            ) old_degrade
ON      mbr.mbr_id = old_degrade.member_id
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
            ) belong
ON      mbr.mbr_id = belong.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,cur_growth -- 当前成长值
                            ,overdue_growth_next1m -- 即将过期成长值
                    FROM    edw_prd.dws_mbr_score_growth_df
                    WHERE   ds = '${bizdate}'
                ) score
ON      mbr.mbr_id = score.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id -- 会员id
                            ,TO_CHAR(bill_time,'yyyy-mm-dd') AS bill_time -- 最近一次消费时间
                            ,store_name -- 最近一次消费门店
                            ,actual_bill_money -- 最近一次消费金额
                            ,total_counts -- 近1年内累计消费门店数
                    FROM    (
                                SELECT  *
                                        ,COUNT(DISTINCT store_name) OVER (PARTITION BY mbr_id ) AS total_counts -- 一年内总消费次数
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC ) AS rn
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds >= '20220822'
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                            ) temp
                    WHERE   rn = 1
                ) bill
ON      mbr.mbr_id = bill.mbr_id
WHERE   (
            mbr_level_name = '黑海'
            AND     cur_growth - overdue_growth_next1m + 400 >= 12000
            AND     cur_growth - overdue_growth_next1m < 12000
) -- OR      (
--             mbr_level_name = '金海'
--             AND     cur_growth - overdue_growth_next1m + 400 >= 6000
--             AND     cur_growth - overdue_growth_next1m < 6000
-- )
-- OR      (
--             mbr_level_name = '银海'
--             AND     cur_growth - overdue_growth_next1m + 400 >= 2000
--             AND     cur_growth - overdue_growth_next1m < 2000
-- )
;

SELECT  COUNT(DISTINCT member_id)
FROM    edw_prd.dws_mbr_member_level_mi
WHERE   ms = '202308'
AND     TO_CHAR(lastlvdowndate,'yyyymm') IN ('202307','202308')
;

;

SELECT  DISTINCT member_id
FROM    edw_prd.dws_mbr_member_level_mi
WHERE   ms = '202308'
AND     TO_CHAR(lastlvdowndate,'yyyymm') IN ('202308')
UNION
SELECT  DISTINCT t1.mbr_id AS member_id
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
                    ,mbr_level_code
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230629'
            AND     mbr_status_code = '0'
            AND     mbr_level_code IN (1,2,3,4)
        ) t1
INNER JOIN  (
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,mbr_name
                        ,mbr_level_code
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '20230701'
                AND     mbr_status_code = '0'
                AND     mbr_level_code IN (1,2,3,4)
            ) t2
ON      t1.mbr_id = t2.mbr_id
WHERE   -- 黑海降级
(
            t1.mbr_level_code = 4
            AND     t2.mbr_level_code IN (1,2,3)
) -- 金海降级
OR      (
            t1.mbr_level_code = 3
            AND     t2.mbr_level_code IN (1,2)
) -- 银海降级
OR      (
            t1.mbr_level_code = 2
            AND     t2.mbr_level_code IN (1)
)
;