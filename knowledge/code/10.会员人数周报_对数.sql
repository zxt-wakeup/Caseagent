--odps sql 
--********************************************************************--
--创建时间:2023-08-01 09:41:11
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

SELECT  COUNT(1)
FROM    cmdm.dim_mbr_basic t1
JOIN    cmdm.dim_mbr_basic t2
ON      t1.ds = 20230726
AND     t2.ds = 20230725
AND     t1.mbr_id = t2.mbr_id
AND     t1.mbr_level_code = 4
AND     t2.mbr_level_code < 4
AND     t1.mbr_status_code = 0
AND     t2.mbr_status_code = 0
;

-- 1525
-- 26是黑海,25不存在
SELECT  COUNT(1)
FROM    (
            SELECT  DISTINCT mbr_id
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = 20230726
            AND     mbr_level_code = 4
            AND     mbr_status_code = 0
        ) t1
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = 20230725
            ) t2
ON      t1.mbr_id = t2.mbr_id
WHERE   t2.mbr_id IS NOT NULL
;

SELECT  COUNT(DISTINCT mbr_id)
FROM    cmdm.dim_mbr_basic
WHERE   ds = 20230726
AND     mbr_level_code = 4
AND     mbr_status_code = 0
;

SELECT  value_after
        ,COUNT(DISTINCT CASE WHEN subject = 'LEVEL' AND (abs(value_after - value_before) = 1) THEN member_id END)
FROM    udi.src_mbr_member_opt_log_di
WHERE   ds = 20230726
AND     STATUS = 0
AND     subject = 'LEVEL'
GROUP BY value_after
;

-- value_after	_c1
-- 2	24761
-- 3	4589
-- 4	1528
SELECT  COUNT(DISTINCT t1.mbr_id)
FROM    cmdm.dim_mbr_basic t1
JOIN    cmdm.dim_mbr_basic t2
ON      t1.ds = 20230726
AND     t2.ds = 20230725
AND     t1.mbr_id = t2.mbr_id
AND     t1.mbr_level_code = 4
AND     t2.mbr_level_code < 4
;

SELECT  *
FROM    (
            SELECT  DISTINCT CASE    WHEN subject = 'LEVEL'
                                AND (
                                        abs(value_after - value_before) = 1
                            ) THEN member_id
                             END AS member_id
            FROM    udi.src_mbr_member_opt_log_di
            WHERE   ds = 20230726
            AND     STATUS = 0
            AND     subject = 'LEVEL'
            AND     value_after = 4
        ) t1
FULL JOIN   (
                SELECT  DISTINCT t1.mbr_id
                FROM    cmdm.dim_mbr_basic t1
                JOIN    cmdm.dim_mbr_basic t2
                ON      t1.ds = 20230726
                AND     t2.ds = 20230725
                AND     t1.mbr_id = t2.mbr_id
                AND     t1.mbr_level_code = 4
                AND     t2.mbr_level_code < 4
            ) t2
ON      t1.member_id = t2.mbr_id
WHERE   t2.mbr_id IS NULL
OR      t1.member_id IS NULL
;

-- 明细对比
-- src_mbr_member_opt_log_di
SELECT  *
FROM    udi.src_mbr_member_opt_log_di
WHERE   ds IN (20230726,20230725)
AND     STATUS = 0
AND     subject = 'LEVEL'
AND     member_id = 'n-84207689'
;

-- dim_mbr_basic
SELECT  mbr_id
        ,mbr_country
        ,mbr_level_code
        ,mbr_level_name
        ,mbr_mobile
        ,reg_channel
        ,reg_time
        ,create_time
        ,modify_time
        ,ds
FROM    cmdm.dim_mbr_basic
WHERE   ds BETWEEN 20230724 AND 20230729
AND     mbr_id = 'n-84207689'
;

-- 流失用户对数
SELECT  mbr_bill.ds
        ,mbr_level_name
        ,COUNT(DISTINCT CASE WHEN TO_CHAR(last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(mbr_bill.ds,'yyyymmdd'),-181,'dd'),'yyyymmdd') THEN mbr_bill.mbr_id END) AS lost_180days_mbr_person_num -- 当天180天流失会员人数
FROM    edw_prd.dws_mbr_bill_df mbr_bill
INNER JOIN  (
                SELECT  DISTINCT ds
                        ,mbr_id
                        ,mbr_level_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds BETWEEN 20230727 AND 20230731
                AND     mbr_level_code = 4
                AND     mbr_status_code = 0
            ) mbr
ON      mbr_bill.mbr_id = mbr.mbr_id
AND     mbr_bill.ds = mbr.ds
WHERE   mbr_bill.ds BETWEEN 20230727 AND 20230731
GROUP BY mbr_bill.ds
         ,mbr_level_name
ORDER BY mbr_bill.ds DESC
;

SELECT  '${yesterdat}'
        ,'${bizdate}'
;

