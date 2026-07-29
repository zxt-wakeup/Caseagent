--odps sql 
--********************************************************************--
--创建时间:2023-07-27 14:04:25
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

SELECT  ds
        ,COUNT(DISTINCT pos.mbr_id) mbr_num
        ,sum(person_cou) / COUNT(DISTINCT pos_id) per_table_avg_mbr_num
        ,COUNT(DISTINCT pos_id) pos_num
        ,SUM(actual_bill_money) / COUNT(DISTINCT pos_id) per_table_avg_mbr_num
        ,SUM(actual_bill_money) AS actual_bill_money_sum
        ,SUM(bill_origin_money) AS origin_bill_money_sum
FROM    edw_prd.dwd_trd_pos_bill_di pos
WHERE   ds IN ('20230104','20230111','20230118','20230125','20230201','20230208','20230215','20230222','20230301','20230308','20230315','20230322','20230329','20230405','20230412','20230419','20230426','20230503','20230510','20230517','20230524','20230531','20230607','20230614','20230621','20230628')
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
GROUP BY ds
ORDER BY ds
;


-- 桌数不能直接求和,数不准确,桌数 一般理解为单数
SELECT  ds
        ,SUM(busi_table_cou)
        ,COUNT(DISTINCT table_no) table_cnt
        ,COUNT(DISTINCT pos_id) pos_num
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds > 20230720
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
GROUP BY ds
;

