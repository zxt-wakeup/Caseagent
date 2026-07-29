SELECT  COUNT(CASE WHEN mbr_level_name = '红海' AND cur_growth - overdue_growth_next1m > 1600 THEN mbr.mbr_id ELSE NULL END) AS 红海人数
        ,COUNT(CASE WHEN mbr_level_name = '银海' AND cur_growth - overdue_growth_next1m > 5600 THEN mbr.mbr_id ELSE NULL END) AS 银海人数
        ,COUNT(CASE WHEN mbr_level_name = '金海' AND cur_growth - overdue_growth_next1m > 11600 THEN mbr.mbr_id ELSE NULL END) AS 金海人数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230801'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '20230801'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
            ) belong
ON      mbr.mbr_id = belong.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,cur_growth -- 当前成长值
                            ,overdue_growth_next1m -- 即将过期成长值
                    FROM    edw_prd.dws_mbr_score_growth_df
                    WHERE   ds = '20230801'
                ) score
ON      mbr.mbr_id = score.mbr_id
;

-- 明细
DROP TABLE Flow_pool_2_tmp_0803;
CREATE TABLE Flow_pool_2_tmp_0803
LIFECYCLE 3 AS
SELECT  DISTINCT belong.belong_store_name AS 会员归属门店
        ,mbr.mbr_id AS 会员ID
        ,mbr.mbr_level_name AS 当前会员等级
        ,mbr.mbr_mobile AS 手机号
        ,mbr.mbr_name AS 姓名
        ,score.cur_growth AS 当前成长值
        ,score.overdue_growth_next1m AS 即将过期成长值
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230801'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '20230801'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
            ) belong
ON      mbr.mbr_id = belong.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,cur_growth -- 当前成长值
                            ,overdue_growth_next1m -- 即将过期成长值
                    FROM    edw_prd.dws_mbr_score_growth_df
                    WHERE   ds = '20230801'
                ) score
ON      mbr.mbr_id = score.mbr_id
WHERE   (
            mbr_level_name = '红海'
            AND     cur_growth - overdue_growth_next1m > 1600
)
OR      (
            mbr_level_name = '银海'
            AND     cur_growth - overdue_growth_next1m > 5600
)
OR      (
            mbr_level_name = '金海'
            AND     cur_growth - overdue_growth_next1m > 11600
)
;

SELECT  COUNT(*)
FROM    Flow_pool_2_tmp_0803
;


select * FROM alg_prd_dev.flow_pool_2_tmp_0803;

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
                            )
                            WHEN mbr_level_name = '金海' THEN 6000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            )
                            WHEN mbr_level_name = '银海' THEN 2000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            )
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
            WHERE   ds = '20230801'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '20230801'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
            ) belong
ON      mbr.mbr_id = belong.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,cur_growth -- 当前成长值
                            ,overdue_growth_next1m -- 即将过期成长值
                    FROM    edw_prd.dws_mbr_score_growth_df
                    WHERE   ds = '20230801'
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
                                WHERE   ds >= '20220724'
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
)
OR      (
            mbr_level_name = '金海'
            AND     cur_growth - overdue_growth_next1m + 400 >= 6000
            AND     cur_growth - overdue_growth_next1m < 6000
)
OR      (
            mbr_level_name = '银海'
            AND     cur_growth - overdue_growth_next1m + 400 >= 2000
            AND     cur_growth - overdue_growth_next1m < 2000
)
;