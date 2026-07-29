--odps sql 
--********************************************************************--
--创建时间:2023-08-03 14:04:43
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

-- 服务通知数据需求	
-- 数据需求条件	具体数据
-- 小程序订阅消息【优惠券发放通知】 可触达会员数	
-- 小程序订阅消息【优惠券待领取通知】 可触达会员数	
CREATE TABLE subscribe_type_tmp_0803
LIFECYCLE 3 AS
SELECT  DISTINCT member_id
        ,'发放通知' AS types
FROM    (
            SELECT  member_id
                    ,subscribe_count
                    ,send_count
                    ,ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY update_time DESC ) rk1
            FROM    udi.src_ope_wechat_subscribe_relation_di
            WHERE   ds > 0
            AND     template_id = 'vl6RM9pIrN4YJhom3LECwSk6ulFVVxO3Tm40zEf9WDM'
        ) t
WHERE   rk1 = 1
AND     (
            subscribe_count - send_count
) > 0
UNION ALL
SELECT  DISTINCT member_id
        ,'待领取通知' AS types
FROM    (
            SELECT  member_id
                    ,subscribe_count
                    ,send_count
                    ,ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY update_time DESC ) rk1
            FROM    udi.src_ope_wechat_subscribe_relation_di
            WHERE   ds > 0
            AND     template_id = 'gyLk9mR2zq8qJRvPZntDYLBx8erbC26ehHKrbH3aWn4'
        ) t
WHERE   rk1 = 1
AND     (
            subscribe_count - send_count
) > 0
;

SELECT  *
FROM    subscribe_type_tmp_0803
LIMIT   10
;

SELECT  types
        ,COUNT(1)
FROM    subscribe_type_tmp_0803
GROUP BY types
;

-- 会员属于测试门店归属会员且小程序订阅消息【优惠券发放通知】 可触达人数	
-- 员属于测试门店归属会员且小程序订阅消息【优惠券待领取通知】 可触达人数	
SELECT  COUNT(DISTINCT CASE WHEN types = '发放通知' THEN mbr.mbr_id ELSE NULL END) AS 发放通知人数
        ,COUNT(DISTINCT CASE WHEN types = '待领取通知' THEN mbr.mbr_id ELSE NULL END) AS 待领取通知人数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
            ) belong
ON      mbr.mbr_id = belong.mbr_id
INNER JOIN  (
                -- 关联【优惠券发放通知】人群
                SELECT  DISTINCT member_id
                        ,types
                FROM    subscribe_type_tmp_0803
            ) subscribe
ON      mbr.mbr_id = subscribe.member_id
;

-- 【优惠券发放通知】 可触达且会员归属测试门店且 23年历史消费1单会员数	
-- 【优惠券待领取通知】 可触达且会员归属测试门店且 23年历史消费1单会员数
SELECT  COUNT(DISTINCT CASE WHEN types = '发放通知' THEN mbr.mbr_id ELSE NULL END) AS 发放通知人数
        ,COUNT(DISTINCT CASE WHEN types = '待领取通知' THEN mbr.mbr_id ELSE NULL END) AS 待领取通知人数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
            ) belong
ON      mbr.mbr_id = belong.mbr_id
INNER JOIN  (
                -- 关联【优惠券发放通知】人群
                SELECT  DISTINCT member_id
                        ,types
                FROM    subscribe_type_tmp_0803
            ) subscribe
ON      mbr.mbr_id = subscribe.member_id
INNER JOIN  (
                SELECT  mbr_id
                        ,COUNT(DISTINCT pos_id) AS pos_num
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= 20230101
                AND     pay_status = '2'
                AND     store_type = '大陆'
                AND     sales_mode = 1
                AND     busi_table_cou > 0
                AND     (
                            mbr_id IS NOT NULL
                            AND     mbr_id != ''
                )
                AND     (
                            is_empl_dining = 0
                            OR      discount_rate > 80
                )
                GROUP BY mbr_id
                HAVING  pos_num = 1
            ) pos
ON      mbr.mbr_id = pos.mbr_id
;

-- 【优惠券发放通知】 可触达且会员归属测试门店且 【红海】会员22年10月1日~23年8月1日期间成长值>1600	
-- 【优惠券发放通知】 可触达且会员归属测试门店且 【银海】会员22年10月1日~23年8月1日期间成长值>5200	
-- 【优惠券发放通知】 可触达且会员归属测试门店且 【金海】会员22年10月1日~23年8月1日期间成长值>11200	
;

SELECT  COUNT(CASE WHEN mbr_level_name = '红海' AND cur_growth - overdue_growth_next1m > 1600 THEN mbr.mbr_id ELSE NULL END) AS 红海人数
        ,COUNT(CASE WHEN mbr_level_name = '银海' AND cur_growth - overdue_growth_next1m > 5200 THEN mbr.mbr_id ELSE NULL END) AS 银海人数
        ,COUNT(CASE WHEN mbr_level_name = '金海' AND cur_growth - overdue_growth_next1m > 11200 THEN mbr.mbr_id ELSE NULL END) AS 金海人数
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_status_code = '0'
        ) mbr
INNER JOIN  (
                SELECT  mbr_id
                        ,belong_store_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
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
INNER JOIN  (
                -- 关联【优惠券发放通知】人群
                SELECT  DISTINCT member_id
                FROM    subscribe_type_tmp_0803
                WHERE   types = '发放通知'
            ) subscribe
ON      mbr.mbr_id = subscribe.member_id
;

