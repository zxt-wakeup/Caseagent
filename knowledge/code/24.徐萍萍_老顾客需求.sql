--odps sql 
--********************************************************************--
--创建时间:2023-07-26 17:57:51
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

SELECT  pos.store_name
        ,pos.mbr_id
        ,mbr.mbr_mobile
        ,pos_num
        ,actual_bill_money_sum
FROM    (
            SELECT  store_name
                    ,mbr_id
                    ,COUNT(DISTINCT pos_id) pos_num
                    ,SUM(actual_bill_money) AS actual_bill_money_sum
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN '20230401' AND '${bizdate}'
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
            AND     store_name IN ('')
            GROUP BY store_name
                     ,mbr_id
        ) pos
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                        ,mbr_mobile
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
            ) mbr
ON      pos.mbr_id = mbr.mbr_id
;