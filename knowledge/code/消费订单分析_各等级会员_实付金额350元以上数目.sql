--odps sql 
--********************************************************************--
--创建时间:2023-06-21 13:49:26
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--这个订单金额分析汇总和明细表，我需要增加订单实付的平均金额，5月数据增加字段4月有消费会员人数，6月数据增加字段5月有消费会员人数


--CREATE TABLE uat.pos_detail LIFECYCLE 1 AS

--明细
SELECT  ds
        ,mbr_level_name
        ,COUNT(a.mbr_id) AS pos_cnt
        ,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
        ,COUNT(if_350) AS pos_cnt_350
        ,COUNT(DISTINCT if_350) AS mbr_cnt_350
        ,SUM(a.actual_bill_money) / COUNT(a.mbr_id) AS pos_avg
        ,COUNT(b.mbr_id) AS last_month_mbr_cnt
        ,COUNT_IF(b.actual_bill_money > 350) AS last_mbr_cnt_350
FROM    (
            SELECT  ds
                    ,mbr_level_name
                    ,a.mbr_id
                    ,actual_bill_money
                    ,IF(actual_bill_money > 350,a.mbr_id,NULL) AS if_350
            FROM    (
                        SELECT  mbr_id
                                ,actual_bill_money
                                ,ds
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds <= '20230531'
                        AND     ds >= '20230501'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  mbr_id
                                ,mbr_level_name
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                        AND     mbr_status_code = '0'
                    ) b
            ON      a.mbr_id = b.mbr_id
        ) a
LEFT JOIN   (
                --4月有消费的人数--4月消费350以上的
                SELECT  mbr_id
                        ,SUM(actual_bill_money) AS actual_bill_money
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds <= '20230430'
                AND     ds >= '20230401'
                AND     mbr_id IS NOT NULL
                GROUP BY mbr_id
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY ds
         ,mbr_level_name
ORDER BY ds,mbr_level_name

UNION

SELECT  ds
        ,mbr_level_name
        ,COUNT(a.mbr_id) AS pos_cnt
        ,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
        ,COUNT(if_350) AS pos_cnt_350
        ,COUNT(DISTINCT if_350) AS mbr_cnt_350
        ,SUM(a.actual_bill_money) / COUNT(a.mbr_id) AS pos_avg
        ,COUNT(b.mbr_id) AS last_month_mbr_cnt
        ,COUNT_IF(b.actual_bill_money > 350) AS last_mbr_cnt_350
FROM    (
            SELECT  ds
                    ,mbr_level_name
                    ,a.mbr_id
                    ,actual_bill_money
                    ,IF(actual_bill_money > 350,a.mbr_id,NULL) AS if_350
            FROM    (
                        SELECT  mbr_id
                                ,actual_bill_money
                                ,ds
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds <= '20230631'
                        AND     ds >= '20230601'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  mbr_id
                                ,mbr_level_name
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                        AND     mbr_status_code = '0'
                    ) b
            ON      a.mbr_id = b.mbr_id
        ) a
LEFT JOIN   (
                --4月有消费的人数--4月消费350以上的
                SELECT  mbr_id
                        ,SUM(actual_bill_money) AS actual_bill_money
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds <= '20230531'
                AND     ds >= '20230501'
                AND     mbr_id IS NOT NULL
                GROUP BY mbr_id
            ) b
ON      a.mbr_id = b.mbr_id
GROUP BY ds
         ,mbr_level_name
ORDER BY ds,mbr_level_name


---------------------------------------------------------------------------------------------------------------------------------汇总
SELECT  
SUBSTR (ds,5,2) as ds 
,mbr_level_name
,COUNT(a.mbr_id) AS pos_cnt
,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
,COUNT(if_350) AS pos_cnt_350
,COUNT(DISTINCT if_350) AS mbr_cnt_350
,SUM(a.actual_bill_money) / COUNT(a.mbr_id) AS pos_avg
,COUNT(DISTINCT  b.mbr_id) AS last_month_mbr_cnt
,COUNT(DISTINCT  IF(b.actual_bill_money > 350,b.mbr_id,NULL)) AS last_mbr_cnt_350
FROM    (
            SELECT  ds
                    ,mbr_level_name
                    ,a.mbr_id
                    ,actual_bill_money
                    ,IF(actual_bill_money > 350,a.mbr_id,NULL) AS if_350
            FROM    (
                        SELECT  mbr_id
                                ,actual_bill_money
                                ,ds
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds <= '20230531'
                        AND     ds >= '20230501'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  mbr_id
                                ,mbr_level_name
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                        AND     mbr_status_code = '0'
                    ) b
            ON      a.mbr_id = b.mbr_id
        ) a
LEFT JOIN   (
                --4月有消费的人数--4月消费350以上的
                SELECT  mbr_id
                        ,SUM(actual_bill_money) AS actual_bill_money
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds <= '20230430'
                AND     ds >= '20230401'
                AND     mbr_id IS NOT NULL
                GROUP BY mbr_id
            ) b
ON      a.mbr_id = b.mbr_id

GROUP BY SUBSTR (ds,5,2)
,mbr_level_name
ORDER BY SUBSTR (ds,5,2)
,mbr_level_name


UNION


SELECT  
SUBSTR (ds,5,2) as ds 
,mbr_level_name
,COUNT(a.mbr_id) AS pos_cnt
,COUNT(DISTINCT a.mbr_id) AS mbr_cnt
,COUNT(if_350) AS pos_cnt_350
,COUNT(DISTINCT if_350) AS mbr_cnt_350
,SUM(a.actual_bill_money) / COUNT(a.mbr_id) AS pos_avg
,COUNT(DISTINCT  b.mbr_id) AS last_month_mbr_cnt
,COUNT(DISTINCT  IF(b.actual_bill_money > 350,b.mbr_id,NULL)) AS last_mbr_cnt_350
FROM    (
            SELECT  ds
                    ,mbr_level_name
                    ,a.mbr_id
                    ,actual_bill_money
                    ,IF(actual_bill_money > 350,a.mbr_id,NULL) AS if_350
            FROM    (
                        SELECT  mbr_id
                                ,actual_bill_money
                                ,ds
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds <= '20230631'
                        AND     ds >= '20230601'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  mbr_id
                                ,mbr_level_name
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                        AND     mbr_status_code = '0'
                    ) b
            ON      a.mbr_id = b.mbr_id
        ) a
LEFT JOIN   (
                --4月有消费的人数--4月消费350以上的
                SELECT  mbr_id
                        ,SUM(actual_bill_money) AS actual_bill_money
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds <= '20230530'
                AND     ds >= '20230501'
                AND     mbr_id IS NOT NULL
                GROUP BY mbr_id
            ) b
ON      a.mbr_id = b.mbr_id

GROUP BY SUBSTR (ds,5,2)
,mbr_level_name
ORDER BY SUBSTR (ds,5,2)
,mbr_level_name