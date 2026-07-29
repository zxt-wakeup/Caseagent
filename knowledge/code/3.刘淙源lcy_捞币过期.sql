



DROP TABLE IF EXISTS liucy0517 ;

CREATE TABLE liucy0517 LIFECYCLE 1 AS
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
            AND     mbr_status_name = '有效'    --AND     overdue_score_scope IN ('401-500区间','501-1200区间','大于1200')
            AND     overdue_score >= '301'    --and freeze_score = '0'
            and     ( cur_score - freeze_score ) >= overdue_score    --可用捞币>即将过期捞币
        ) a INNER
JOIN    (
            SELECT  belong_province_name
                    ,belong_city_name
                    ,mbr_id
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '${bizdate}'
        ) b
ON      a.mbr_id = b.mbr_id    --where 会员等级 in ( '银海','金海','黑海')
;

SELECT  COUNT(*)
FROM    liucy0517
;

SELECT  COUNT(*)
FROM    liucy0517
WHERE   当前冻结捞币 > 0
;

SELECT  *
FROM   alg_prd_dev.liucy0517
WHERE   当前冻结捞币 > 0
LIMIT   100
;
-- -- 2023年7月24日:二季度过期捞币

-- DROP TABLE IF EXISTS liucy0517 ;

-- CREATE TABLE liucy0517 LIFECYCLE 1 AS
-- SELECT  DISTINCT SUBSTR(ds,1,6) 月份    -- mbr_id
--         ,mbr_level_name 会员等级
--         ,mbr_mobile 手机号    -- ,mbr_discnt_name 会员折扣
--         -- ,mbr_status_name 会员状态
--         -- ,score_date 日期
--         -- ,cur_score 当前剩余捞币
--         -- ,freeze_score 当前冻结捞币
--         ,overdue_score 过期捞币                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             
--         ,cur_score - freeze_score 可用捞币    -- ,overdue_score_scope 过期或即将过期捞币区间
--         -- ,overdue_score_type 过期类型
--         -- ,message 短信
--         ,bill_time 消费时间
--         ,belong_store_name 归属门店
-- FROM    uds.ads_mbr_overdue_score_df
-- WHERE   ds in ('20230430','20230531','20230630')
-- AND     overdue_score_type = '下月即将过期'
-- AND     mbr_status_name = '有效'
-- and     ( cur_score - freeze_score ) >= overdue_score
-- ;

-- SELECT   月份,COUNT(*)
-- FROM    liucy0517
-- -- WHERE   当前冻结捞币 > 0
-- GROUP BY 月份
-- ;

-- SELECT  *
-- FROM    liucy0517
-- -- WHERE   当前冻结捞币 > 0
-- LIMIT   100
-- ;


-- select * from liucy0517 where 月份 = 202304;