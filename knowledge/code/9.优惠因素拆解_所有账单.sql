-- 1.综合优惠拆解：拆解形式同”优惠活动对考核桌数影响拆解“看板，美团抖音下钻至具体活动名称（同渠道营销看板活动名称字段）				
-- 2.单优惠拆解：仅使用一种优惠的账单，各优惠导致考核桌数下降的占比				
-- 3.组合优惠因素拆解：叠加使用多种优惠的账单，各优惠组合导致考核桌数下降的占比				
-- 示例：				
-- 优惠名称 or 优惠组合	使用了该优惠帐单数	导致桌数下降占比		（券优惠金额/账单总优惠金额）*（考核前桌数-考核桌数）
-- 渠道优惠_pos粒度
DROP TABLE alg_prd_dev.single_coupon_tmp_0915
;

-- 单优惠拆解
CREATE TABLE alg_prd_dev.single_coupon_tmp_0915
LIFECYCLE 1 AS
SELECT  channel
        ,activity_name_group 单优惠
        ,COUNT(DISTINCT pos_id) 使用了该优惠帐单数
        ,SUM(weight * table_num_sub) 导致桌数下降占比
FROM    (
            SELECT  pos_id
                    ,weight
                    ,(
                                table_num_assess_before - table_num_assess
                    ) AS table_num_sub
                    ,activity_parent_type AS channel
                    ,CONCAT_WS('_',activity_parent_type,activity_type,activity_name) AS activity_name_group
            FROM    (
                        SELECT  busi_date
                                ,store_code
                                ,store_name
                                ,activity_parent_type
                                ,activity_type
                                ,activity_name
                                ,pos_id
                                ,busi_table_cou --统计桌数
                                ,table_num_assess_before --考核桌数_折算前
                                ,table_num_assess --考核桌数
                                ,CASE   WHEN total_reduce_money = 0 THEN 1
                                        WHEN total_reduce_money != 0 THEN (
                                                    reduce_money / total_reduce_money
                                        )
                                END AS weight
                        FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                        WHERE   ms BETWEEN 202301 AND 202309
                    ) t1
            GROUP BY pos_id
                     ,weight
                     ,(
                                 table_num_assess_before - table_num_assess
                     )
                     ,activity_parent_type
                     ,activity_type
                     ,activity_name
        ) tt
GROUP BY channel
         ,activity_name_group
;

SELECT  *
FROM    alg_prd_dev.single_coupon_tmp_0915
LIMIT   100
;

SELECT  COUNT(1)
FROM    alg_prd_dev.single_coupon_tmp_0915
;

-- 组合优惠因素拆解
CREATE TABLE alg_prd_dev.group_coupon_tmp_0915
LIFECYCLE 1 AS
SELECT  IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解') AS 拆解类型
        ,CONCAT_WS('&',activity_name_group) AS 优惠组合
        ,COUNT(DISTINCT pos_id) 使用了该优惠帐单数
        ,SUM(weight * table_num_sub) 导致桌数下降占比
FROM    (
            SELECT  pos_id
                    ,weight
                    ,(
                                table_num_assess_before - table_num_assess
                    ) AS table_num_sub
                    ,COLLECT_SET(
                                CONCAT_WS('_',activity_parent_type,activity_type,activity_name)
                    ) AS activity_name_group
            FROM    (
                        SELECT  busi_date
                                ,store_code
                                ,store_name
                                ,activity_parent_type
                                ,activity_type
                                ,activity_name
                                ,pos_id
                                ,busi_table_cou --统计桌数
                                ,table_num_assess_before --考核桌数_折算前
                                ,table_num_assess --考核桌数
                                ,CASE   WHEN total_reduce_money = 0 THEN 1
                                        WHEN total_reduce_money != 0 THEN (
                                                    reduce_money / total_reduce_money
                                        )
                                END AS weight
                        FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                        WHERE   ms BETWEEN 202301 AND 202309
                    ) t1
            GROUP BY pos_id
                     ,weight
                     ,(
                                 table_num_assess_before - table_num_assess
                     )
        ) tt
GROUP BY activity_name_group
         ,IF(SIZE(activity_name_group) > 1,'组合优惠因素拆解','单优惠拆解')
;

SELECT  *
FROM    alg_prd_dev.group_coupon_tmp_0915
LIMIT   100
;

SELECT  COUNT(1)
FROM    alg_prd_dev.group_coupon_tmp_0915
;