--odps sql 
--********************************************************************--
--创建时间:2023-08-15 11:30:16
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

DROP TABLE IF EXISTS qifeng0815_level_tmp
;

CREATE TABLE qifeng0815_level_tmp
LIFECYCLE 1 AS
SELECT  t1.*
        ,t2.last_bill_time 上次消费时间 -- ,DATEDIFF(TO_DATE(t1.升级日期,'yyyymmdd'),t2.last_bill_time) AS 上次消费距今天数
FROM    (
            -- SELECT  *
            -- FROM    alg_prd_dev.level_0619_temp
            -- -- UNION ALL
            -- SELECT  *
            -- FROM    alg_prd_dev.level_0619_temp_new_new
            SELECT  *
            FROM    alg_prd_dev.level_0619_temp
        ) t1
LEFT OUTER JOIN (
                    SELECT  ds
                            ,mbr_id
                            ,last_bill_time
                    FROM    edw_prd.dws_mbr_bill_df
                    WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
                ) t2
ON      t1.会员ID = CONCAT('A',t2.mbr_id) -- AND t1.升级日期 = TO_CHAR(DATE_ADD(TO_DATE(t2.ds,'yyyymmdd'),1),'yyyymmdd')
;

SELECT  *
FROM    alg_prd_dev.qifeng0815_level_tmp
LIMIT   100
;
