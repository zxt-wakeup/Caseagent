--odps sql 
--********************************************************************--
--创建时间:2023-12-21 09:29:21
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--1.0 黑产大盘

SELECT
mbr_id 
FROM alg_prd.dws_anticheat_blackwhite_list_hi
WHERE type = 'black' 
AND ds >= '20230508'
AND mbr_id NOT IN (
--剔除误伤会员
SELECT  key
FROM    (
            SELECT  key
            FROM    alg_prd.dws_anticheat_rule_hi
            WHERE   type = 'mbr'
            AND     ds BETWEEN "20231208" AND "20231211"
            AND     hh <= '24'
            AND     rule_code IN ('fr002001','fr001901')
            AND     execute_code = '1'
            GROUP BY key
            HAVING  key IN (
                        SELECT  login_id AS mbr_id
                        FROM    udi.ods_emr_events_di
                        WHERE   ds BETWEEN "20231208" AND "20231211"
                        AND     login_id IS NOT NULL
                        AND     login_id != ''
                        AND     model IS NOT NULL
                        AND     track_signup_original_id IS NOT NULL
                        AND     all_platform = '门店点餐系统'
                        GROUP BY login_id
                    ) 
        ) 
WHERE   key NOT IN (
            SELECT  mbr_id
            FROM    alg_prd.dws_anticheat_blackwhite_list_hi
            WHERE   type = 'black'
            AND     ds >= '20230508'
            AND     ds < '20231208'
            GROUP BY mbr_id
            HAVING  mbr_id IS NOT NULL
        ) 
        )


-- 2.0 黑产当前正在被封禁的

SELECT  id
        ,type
        ,code
        ,mobile
        ,member_id
        ,next_register_time
        ,gmt_create
        ,extra_info
        ,expire_time --过期时间
        ,prompt
        ,priority
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND code LIKE '%fr%'
AND expire_time >= GETDATE()



SELECT  id
        ,type
        ,code
        ,mobile
        ,member_id
        ,next_register_time
        ,gmt_create
        ,extra_info
        ,expire_time --过期时间
        ,prompt
        ,priority
FROM    udi.src_crm_black_record_df --冻结
WHERE   ds = ${bizdate} 
AND code LIKE '%fr%'
AND expire_time >= GETDATE()
AND member_id = 'n-76522647661408'







