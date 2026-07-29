--odps sql 
--********************************************************************--
--创建时间:2023-10-23 15:07:51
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

DROP TABLE IF EXISTS uat.c_xiao_dou_20230824
;

CREATE TABLE IF NOT EXISTS uat.c_xiao_dou_20230824
LIFECYCLE 1 AS
-- 会员投放明细
SELECT  main.activity_id AS 活动id
        ,main.name AS 活动名称
        ,main.username AS 活动创建人
        ,detail.send_time AS 发放时间
        ,detail.coupon_name AS 优惠券类型
        ,detail.benefit_name AS 优惠券名称
        ,detail.discount_price AS 优惠金额
        ,detail.mbr_id AS 领取人会员id
        ,(
                    CASE   WHEN detail.is_hx = 'Y' THEN '已核销'
                            ELSE '未核销'
                    END
        ) AS 是否核销
        ,info.mbr_mobile AS 领取人手机号
FROM    (
            SELECT  *
            FROM    (
                        SELECT  name
                                ,username
                                ,activity_id
                                ,ROW_NUMBER() OVER (PARTITION BY activity_id ORDER BY start_time DESC ) AS rn
                        FROM    udi.src_marketing_benefit_record_df
                        WHERE   ds = '${bizdate}'
                        AND     name LIKE '+86-%'
                        AND     TO_CHAR(start_time,'yyyymmdd') >= '20230801'
                    ) temp
            WHERE   rn = 1
        ) main
LEFT OUTER JOIN (
                    SELECT  *
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = '${bizdate}'
                ) detail
ON      main.activity_id = detail.activity_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,mbr_mobile
                    FROM    cmdm.dim_mbr_basic
                    WHERE   ds = '${bizdate}'
                ) info
ON      detail.mbr_id = info.mbr_id
;

SELECT * FROM uat.c_xiao_dou_20230824 t LIMIT 100;


SELECT count(1) FROM uat.c_xiao_dou_20230824;