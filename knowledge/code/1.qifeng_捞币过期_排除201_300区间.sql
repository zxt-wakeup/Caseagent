-- SELECT  DISTINCT overdue_score_scope
-- FROM    uds.ads_mbr_overdue_score_df
-- WHERE   ds = '${bizdate}'
-- ;
-- 501-1200区间
-- 401-500区间
-- 小于200
-- 200-300区间
-- 大于1200
-- 301-400区间
DROP TABLE IF EXISTS qifeng_lb_0612 ;

CREATE TABLE qifeng_lb_0612 LIFECYCLE 1 AS
SELECT  a.*
        ,belong_province_name 归属省份
        ,belong_city_name 归属城市
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name 会员等级
                    ,mbr_mobile 手机号
                    ,mbr_discnt_name 会员折扣
                    ,belong_store_name 归属门店
                    ,mbr_status_name 会员状态
                    ,score_date 日期
                    ,cur_score 当前剩余捞币
                    ,freeze_score 当前冻结捞币
                    ,cur_score - freeze_score 当前可用捞币
                    ,overdue_score 过期或即将过期捞币
                    ,overdue_score_scope 过期或即将过期捞币区间
                    ,overdue_score_type 过期类型
                    ,message 短信
                    ,bill_time 最后一次消费时间
            FROM    uds.ads_mbr_overdue_score_df
            WHERE   ds = '${bizdate}'
            AND     overdue_score_type = '下月即将过期'
            AND     mbr_status_name = '有效'
            AND     overdue_score_scope <> '200-300区间'
            --and   overdue_score >='1000'
            and     (cur_score - freeze_score) >= overdue_score    --当前可用捞币大于即将过期捞币
        -- LEFT JOIN   (
        --                 SELECT  mbr_id
        --                 FROM    lcy_lbgq_0609
        --             ) c
        -- ON      a.mbr_id = c.mbr_id
        ) a INNER
JOIN    (
            SELECT  belong_province_name
                    ,belong_city_name
                    ,mbr_id
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '${bizdate}'
        ) b
ON      a.mbr_id = b.mbr_id
ORDER BY 过期或即将过期捞币 DESC
-- limit 1100000
-- WHERE   c.mbr_id IS NULL
;

SELECT  COUNT(*)
FROM    qifeng_lb_0612
;

SELECT  *
FROM    alg_prd_dev.qifeng_lb_0612
LIMIT   100
;
-- SELECT  count(*)
-- FROM    qifeng_lb_0612
-- WHERE   过期或即将过期捞币 BETWEEN 101
-- AND     200
-- ;
-- SELECT  count(*)
-- FROM    qifeng_lb_0612
-- WHERE   过期或即将过期捞币 BETWEEN 301
-- AND     400
-- ;
-- SELECT  COUNT(*)
-- FROM    qifeng_lb_0612
-- WHERE   过期或即将过期捞币 NOT BETWEEN 101
-- AND     200
-- AND     过期或即将过期捞币 NOT BETWEEN 301
-- AND     400
-- ;




