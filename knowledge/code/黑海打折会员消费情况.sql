--odps sql 
--********************************************************************--
--创建时间:2023-05-30 15:26:10
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH mbr AS 
    (SELECT  
        t1.mbr_id
        ,IF((CAST(REGEXP_SUBSTR(t1.mbr_discnt_name, '[0-9]+[.]?[0-9]*|[.][0-9]+') AS double) <= 8.8) OR (CAST(REGEXP_SUBSTR(mbr_discount_comments, '[0-9]+[.]?[0-9]*|[.][0-9]+') AS DOUBLE ) <= 8.8),"折扣黑海","非折扣黑海") AS type
    FROM    cmdm.dim_mbr_basic t1
    JOIN    edw_prd.dws_mbr_score_growth_df t2
    ON      t1.mbr_id = t2.mbr_id
    AND     t1.mbr_level_code = 4
    AND     t2.cur_growth >= 12000
    AND     t1.ds = 20220529
    AND     t2.ds = 20220529
    JOIN    cmdm.dim_mbr_basic t3
    ON      t1.mbr_id = t3.mbr_id
    AND     t3.mbr_status_code = 0
    AND     t3.ds = 20230528
    LEFT JOIN 
        udi_dev.manual_mbr_discount_comments_df t4
    ON t1.mbr_id = t4.mbr_id
    AND     t4.ds = 20230517
    )
,bill AS 
    (SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20220529')
SELECT 
    type AS 类型
    ,COUNT(DISTINCT mbr.mbr_id) AS 会员数量
    ,ROUND(COUNT(bill.pos_id) / COUNT(DISTINCT mbr.mbr_id),4) /12 AS 月均消费次数
FROM 
    mbr 
LEFT JOIN 
    bill 
ON mbr.mbr_id = bill.mbr_id
GROUP BY 
    mbr.type
;

