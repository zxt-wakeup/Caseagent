--odps sql 
--********************************************************************--
--创建时间:2023-05-29 14:39:57
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--会员ID、会员手机号、等级、冻结时间、解冻时间那张表
--策略码包含fr和df的，用mbr_id开窗，按create_time desc排序，取第一条,然后取出来的数，取expire_time大于当前时间的
--CREATE TABLE uat.hy20230529 LIFECYCLE 3 AS 

SELECT 
mbr_id
,mbr_level
,mbr_moblie
,createTime
,expireTime
FROM 
(
SELECT 
key AS mbr_id
,split(feature,'\\|')[1] AS mbr_moblie
,split(feature,'\\|')[0] AS mbr_level
,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
,ROW_NUMBER() OVER(PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn 
FROM 
alg_prd.dws_anticheat_rule_hi 
WHERE 
type='mbr'
AND 
ds>='20230508'
AND SUBSTRING(rule_code,1,2)  IN ('fr','bn')
AND execute_code = '1'
)
WHERE rn = 1
AND 
createtime <= '2023-06-01 00:00:00'
AND 
expireTime > GETDATE()









--5月1日至6月1日这期间，一天消费5个城市数及以上的会员,
--表头：日期、会员账号、会员ID、会员等级、消费城市数、会员状态、冻结时间、冻结天数
SELECT  *
--ds
--,b.mbr_id
--,b.mbr_level_name
--,b.mbr_mobile
--,a.pos_city_cnt
--,CASE WHEN c.mbr_id IS NOT  NULL  THEN '冻结' ELSE '未冻结' END AS stutas 
--,c.createtime 
--,CASE WHEN  c.rule_code = 'fr001701' THEN '30' ELSE  '360' END AS fr_day
FROM    (
            SELECT  ds
                    ,key
                    ,pos_city_cnt
            FROM    (
                        SELECT  ds
                                ,key
                                ,pos_city_cnt
                                ,ROW_NUMBER() OVER (PARTITION BY key,ds ORDER BY pos_city_cnt DESC ) AS rn
                        FROM    (
                                    --1.0特征表找到每天会员的特征，去重，取最大消费城市数
                                    SELECT  ds
                                            ,key
                                            ,SPLIT(feature,'\\|')[14] AS pos_city_cnt
                                    FROM    alg_prd.dwd_anticheat_feature_hi
                                    WHERE   ds >= '20230501'
                                    AND     ds <= '20230601'
                                    AND     type = 'mbr'
                                    AND     SPLIT(feature,'\\|')[14] >= 5
                                ) 
                    ) 
            WHERE   rn = 1
        ) a
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
        ) b
ON      a.key = b.mbr_id

LEFT JOIN    --找到策略表执行策略的
    (
                SELECT  mbr_id
                        ,createTime
                        ,expireTime
                        ,rule_code
                FROM    (
                            SELECT  key AS mbr_id
                                    ,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
                                    ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
                                    ,rule_code
                                    ,ROW_NUMBER() OVER (PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn
                            FROM    alg_prd.dws_anticheat_rule_hi
                            WHERE   type = 'mbr'
                            AND     ds>='20230508'
                            --AND     ds <= '20230501'
                            --AND     rule_code IN ( 'fr001701','fr001801')
                            AND     execute_code = '1'
                        ) 
                WHERE   rn = 1
                --AND     expireTime > GETDATE()
            ) c
ON      a.key = c.mbr_id













LEFT JOIN 
(

SELECT 
mbr_id
,mbr_level
,mbr_moblie
,createTime
,expireTime
FROM 
(
SELECT 
ds
,CONCAT('#',cast(key AS string)) AS mbr_id
,split(feature,'\\|')[1] AS mbr_moblie
,split(feature,'\\|')[0] AS mbr_level
,rule_feature
,execute_code
,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
--,execute_msg
,ROW_NUMBER() OVER(PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn 
FROM 
alg_prd.dws_anticheat_rule_hi 
WHERE 
type='mbr'
AND 
ds>='20230501'
AND 
ds<='20230601'
AND rule_code='fr001701'
)
WHERE rn = 1
AND expireTime > GETDATE()

)