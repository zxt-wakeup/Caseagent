-- 会员ID	当前会员等级	手机号	姓名	当前成长值	即将过期成长值	"需增加成长值实现保级（1~400之间）"	
-- 最近一次消费时间（年-月-日）	最近一次消费门店	最近一次消费金额（实收金额）	近1年内累计消费门店数
DROP TABLE IF EXISTS hankun_mbr_grade_0904
;

CREATE TABLE hankun_mbr_grade_0904
LIFECYCLE 1 AS
SELECT  belong.belong_store_name AS 会员归属门店
        ,mbr.mbr_id AS 会员ID
        ,mbr.mbr_level_name AS 当前会员等级
        ,CAST(mbr.mbr_mobile AS STRING) AS 手机号
        ,mbr.mbr_name AS 姓名
        ,score.cur_growth AS 当前成长值
        ,score.overdue_growth_next1m AS 即将过期成长值
        ,(
                    CASE   WHEN mbr_level_name = '金海' THEN 12000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            )
                            WHEN mbr_level_name = '银海' THEN 6000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            )
                            WHEN mbr_level_name = '红海' THEN 2000 - (
                                        score.cur_growth - score.overdue_growth_next1m
                            )
                    END
        ) AS 需增加成长值实现保级
        ,mbr_bill.last_bill_time AS 最近一次消费时间
        ,mbr_bill.last_store AS 最近一次消费门店
        ,mbr_bill.actual_amt_td AS 最近一次消费金额
        ,bill.total_counts AS 近1年内累计消费门店数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_status_code = '0'
        ) mbr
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
                            ,total_counts -- 近1年内累计消费门店数
                    FROM    (
                                SELECT  *
                                        ,COUNT(DISTINCT store_name) OVER (PARTITION BY mbr_id ) AS total_counts -- 一年内总消费次数
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC ) AS rn
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds >= '20220901'
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                            ) temp
                    WHERE   rn = 1
                ) bill
ON      mbr.mbr_id = bill.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,last_store
                        ,last_bill_time
                        ,actual_amt_td
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = '${bizdate}'
            ) mbr_bill
ON      mbr.mbr_id = mbr_bill.mbr_id
WHERE   (
            mbr_level_name = '金海'
            AND     cur_growth - overdue_growth_next1m >= 11600
)
OR      (
            mbr_level_name = '银海'
            AND     cur_growth - overdue_growth_next1m >= 5600
)
OR      (
            mbr_level_name = '红海'
            AND     cur_growth - overdue_growth_next1m >= 1600
)
;

SELECT  COUNT(1)
FROM    hankun_mbr_grade_0904
;