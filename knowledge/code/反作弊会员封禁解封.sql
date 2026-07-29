--odps sql 
--********************************************************************--
--创建时间:2024-09-10 16:37:59
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

DROP TABLE uat.fzb_001;
CREATE TABLE uat.fzb_002 (
	mbr_id STRING,
    mbr_age STRING,
    mbr_sex STRING,
    mbr_name STRING,
    mbr_name1 STRING,
    a  STRING, 
    b STRING,
    c STRING,
    d STRING,
    e STRING,
    k STRING,
    l STRING,
    m STRING,
    n STRING,
    o STRING,
    p STRING,
    q STRING,
    r STRING,
    s STRING
    ) 
STORED AS ALIORC  
LIFECYCLE 10
;

DROP TABLE uat.liu_j_003;
CREATE TABLE uat.liu_j_003 LIFECYCLE 1 AS 
SELECT 
    a.*,IF(b.member_id is not null or d.member_id is not null,'是','否') AS 是否命中过反作弊,
    IF(c.member_id is not null,'是','否') AS 是否被人工解封过
    ,IF(e.member_id is not null,'是','否') AS 当前是否在反作弊封控中
FROM 
    (SELECT * FROm uat.fzb_002) a 
LEFT JOIN 
    (SELECT member_id FROM uds.ads_mbr_ban_di 
    WHERE ds > 0 
    GROUP BY member_id
    ) b 
ON a.mbr_id = b.member_id
LEFT JOIN 
    (SELECT member_id FROM uds.ads_mbr_unblock_di 
    WHERE ds > 0 
    GROUP BY member_id
    ) c
ON a.mbr_id = c.member_id
LEFT JOIN 
    (SELECT  member_id
    FROM    udi.src_crm_black_record_df a
    WHERE   ds = '20240911'
    GROUP BY member_id
    UNION
    SELECT  key member_id
    FROM    alg_prd.dws_anticheat_rule_hi
    WHERE   type = 'mbr'
    AND     ds >= '20230101'
    AND     execute_code = 0
    AND     (
                rule_code NOT LIKE 'fr%'
                OR      rule_code NOT LIKE 'ht%'
                OR      rule_code NOT LIKE 'cp%'
    )
    GROUP BY key
    ) d 
ON a.mbr_id = d.member_id
LEFT JOIN 
   (
               SELECT  member_id
FROM    udi.src_crm_black_record_df a --冻结
INNER JOIN  (
                SELECT  DISTINCT mbr_id
                        ,mbr_level_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '20240911'
                AND     mbr_status_code = 0
            ) b
ON      a.member_id = b.mbr_id
WHERE   ds = 20240911
AND     code LIKE '%fr%' --先看系统封禁  好查找对应的特征的时间
--and code <>'crm_freeze'
-- and gmt_create>='2024-01-01 00:00:00'
AND     expire_time >= GETDATE()
GROUP BY member_id
        ) e
ON a.mbr_id = e.member_id

;


SELECT COUNT(*) FROM uat.liu_j_001;
--封禁时间
--0100000055806993
SELECT * FROM uds.ads_mbr_ban_di 
    WHERE ds > 0
    AND member_id = '0100000055806993'
;
SELECT * FROM uds.ads_mbr_unblock_di 
    WHERE ds > 0 
    AND member_id = '0100000055806993'
;
SELECT  *
FROM    cmdm.dim_mbr_basic
WHERE   ds = '20240909' -- and  mbr_status_code =0
AND     mbr_id = '0100000055806993'