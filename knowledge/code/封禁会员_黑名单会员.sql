--odps sql 
--********************************************************************--
--创建时间:2023-12-21 10:06:11
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT  id
        ,type
        ,code
        ,mobile
        ,member_id
        ,next_register_time
        ,gmt_create
        ,extra_info
        ,expire_time
        ,prompt
        ,priority
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND code LIKE '%fr%'
AND member_id = '0300000055484900'


AND expire_time >= GETDATE()




SELECT  member_id,count(*) AS cnt
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND     code LIKE '%fr%'
GROUP BY member_id
HAVING cnt>1



SELECT  *
FROM    (
            SELECT  member_id
                    ,gmt_modified
                    ,ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY gmt_modified DESC ) AS rn
                    ,comment
                    ,SPLIT_PART(comment,';',3) AS reason
                    ,CASE   WHEN value_after = "0" THEN "df000101"
                            ELSE 'crm_freeze'
                    END AS code
            FROM    udi.src_crm_member_opt_log_df
            WHERE   ds = ${bizdate}
            AND     comment LIKE "%手工调整%"
        )  
        WHERE code = 'df000101'
        AND member_id = '0100000055445417'


            SELECT  *
            FROM    udi.src_crm_member_opt_log_df
            WHERE   ds = ${bizdate}
            AND     member_id = '0100000055445417'  --运营冻结了？策略又冻结？



SELECT  *
        -- member_id
        -- ,next_register_time
        -- ,gmt_create
        -- ,extra_info
        -- ,expire_time
        -- ,prompt
        -- ,priority
        -- ,code
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
-- AND (code LIKE '%fr%' OR  code = 'crm_freeze')
AND member_id = '0100000055301610'





-- 2.0 黑产当前正在被封禁的
SELECT member_id
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND expire_time >= GETDATE()
GROUP BY member_id;



SELECT member_id
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND expire_time >= GETDATE()
GROUP BY member_id;


SELECT DISTINCT code
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND expire_time >= GETDATE()
GROUP BY member_id,mobile;


--黑海会员数
SELECT  count(DISTINCT  mbr_id)
FROM    cmdm.dim_mbr_basic
WHERE   ds = ${bizdate} 
AND     mbr_level_code = '4'


--黑名单会员
SELECT  count(DISTINCT mbr_id) FROM (
SELECT  mbr_id
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = ${bizdate} 
AND     mbr_level_code = '4'
-- AND     mbr_level_code IN ('1','2','3','4')
AND mbr_id IN (
SELECT
mbr_id 
FROM alg_prd.dws_anticheat_blackwhite_list_hi --黑名单
WHERE type = 'black' 
AND ds >= '20230508'
GROUP BY mbr_id 
)
)


--正在封禁会员
SELECT  count(DISTINCT mbr_id) FROM (
SELECT  mbr_id
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = '20230625'
AND     mbr_level_code = '4'
AND mbr_id IN (
SELECT member_id
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate}
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND expire_time >= GETDATE()
GROUP BY member_id
)
)


--黑名单会员
SELECT COUNT(*) FROM 
(
SELECT
mbr_id 
FROM alg_prd.dws_anticheat_blackwhite_list_hi --黑名单
WHERE type = 'black' 
AND ds >= '20230508'
GROUP BY mbr_id )


--正在冻结会员
SELECT COUNT(*) FROM 
(
SELECT member_id
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate}
AND (code LIKE '%fr%' OR code = 'crm_freeze')
-- AND expire_time >= GETDATE()
GROUP BY member_id)



SELECT *
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate}
AND (code LIKE '%fr%' OR code = 'crm_freeze')
AND member_id IN ("n-42249822","n-92446455113696")