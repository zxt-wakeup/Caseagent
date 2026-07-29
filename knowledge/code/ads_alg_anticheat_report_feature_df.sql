--odps sql 
--********************************************************************--
--创建时间:2025-05-19 19:42:07
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH ipad_report AS (
    SELECT  
        a.ds
        ,case when channel=2 then  'PAD举报（会报员到店看板个人信息）'
            else 'PAD举报（服务员首页个人信息）' end AS channel
        ,b.mbr_mobile
        ,a.member_id
        ,b.mbr_level_name
        ,a.reporter_name
        ,a.reporter_store_id
        ,a.reporter_store_name
        ,case 
            when  hour(gmt_create) >=22 or hour(gmt_create) <8 then '22:00-(次)07:59' 
            when  hour(gmt_create) >=17 and hour(gmt_create) <22 then '17:00-21:59' 
            when  hour(gmt_create) >=14 and hour(gmt_create) <17 then '14:00-16:59' 
            else '08:00-13:59' end gmt_create_period
        ,gmt_create
        ,reason
    FROM (
        SELECT
            *
            ,ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY gmt_create DESC) AS rn
        FROM 
        udi.src_mbr_ipad_report_di
        WHERE ds=${bizdate}
        GROUP BY member_id,channel) a 
    LEFT JOIN 
    (
        SELECT  mbr_id
                ,mbr_level_name
                ,mbr_mobile
        FROM    cmdm.dim_mbr_basic
        WHERE   ds = '${bizdate}'
        AND     mbr_status_code = '0'
    ) b ON a.member_id = b.mbr_id 
    where rn=1
)
,in_report AS  (
SELECT  
a.ds
,'内部举报' AS channel
,ENCRYPT_DECRYPT(a.mbr_mobile ,'encrypt') AS mbr_mobile
,b.mbr_id
,b.mbr_level_name
, '-' reporter_name,
  '-' reporter_store_id,
  '-' reporter_store_name,
--   '-' reason,
  '-'  gmt_create_period
FROM 
alg_prd.ads_in_report_di a  
LEFT JOIN 
(
SELECT  mbr_id
        ,mbr_level_name
        ,mbr_mobile
FROM    cmdm.dim_mbr_basic
WHERE   ds = '${bizdate}'
AND     mbr_status_code = '0'
) b 
ON ENCRYPT_DECRYPT(a.mbr_mobile ,'encrypt') = b.mbr_mobile
where  ds>0
)
--冻结次数
,block_log AS (
select a.*
,CASE WHEN rule_type = "bn" THEN 1
WHEN rule_type = "fr" THEN 2
WHEN rule_type = "cp" THEN 3
WHEN rule_type = "ht" THEN 4
ELSE 5 END as priority
FROM 
(
select 
rule_text
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.memberId') as mbr_id
,SUBSTRING(rule_code,1,2) as rule_type
,GET_JSON_OBJECT(execute_msg,'$.createTime') as create_time
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') as expire_time
from alg_prd.dws_anticheat_rule_hi 
where 
ds >= '20230508' 
AND 
ds <= '${bizdate}'
and type='mbr' 
and execute_code=1 
) a 
)
,fr_status AS (
select 
mbr_id,
rule_text,
rule_type,
create_time,
expire_time,
IF(datediff(CAST(expire_time AS DATETIME) ,CAST(create_time AS DATETIME),'dd')=0,1,datediff(CAST(expire_time AS DATETIME) ,CAST(create_time AS DATETIME),'dd')) AS fr_day
from
(
select block_log.*,
ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY priority asc,create_time desc) rn --选取当天当前最新状态
from block_log
) a 
where rn = 1
--AND rule_type = 'fr'
)
,ht_status AS (
select 
mbr_id,
rule_type,
create_time
FROM 
(
select block_log.*,
ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY priority asc,create_time desc) rn --选取当天当前最新状态
from block_log
) a 
WHERE  rn = 1
AND rule_type = 'ht'
)
,fr_cnt AS (
        select mbr_id,count(1) as fr_cnt
        from block_log
        WHERE rule_type = 'fr'
        group by mbr_id
)
,ht_cnt AS (
        select mbr_id,count(1) as ht_cnt
        from block_log
        WHERE rule_type = 'ht'
        group by mbr_id  
)
,whitelist AS (
    select ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile 
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ("white_list","white_list_highpro","white_list_temporary") and ds ='${bizdate}'
    group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
)

INSERT OVERWRITE TABLE alg_prd.ads_report_feature_di PARTITION (ds = '${bizdate}')
SELECT 
uuid() AS data_id
,t1.ds
,t1.channel
,t1.mbr_mobile
,t1.member_id
,t1.mbr_level_name
,fr_status.rule_text
,fr_cnt.fr_cnt
,fr_status.create_time
,fr_status.expire_time
,fr_status.fr_day
,ht_cnt.ht_cnt
,ht_status.create_time AS ht_create_time
,IF (whitelist.mbr_mobile IS NULL ,'否','是') AS if_white 
,getdate() AS etl_time
,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
--新增字段
,t1.reporter_name,
  t1.reporter_store_id,
  t1.reporter_store_name,
--   t1.reason,
 t1.gmt_create_period
FROM 
(
SELECT 
ipad_report.*
FROM 
ipad_report
UNION 
SELECT 
in_report.*
FROM 
in_report
) t1 --1.0合并两份名单
LEFT JOIN 
fr_status --2.0冻结最新天数
ON t1.member_id=fr_status.mbr_id
LEFT JOIN 
fr_cnt
ON t1.member_id=fr_cnt.mbr_id
LEFT JOIN 
ht_status
ON t1.member_id=ht_status.mbr_id
LEFT JOIN 
ht_cnt
ON t1.member_id=ht_cnt.mbr_id
LEFT JOIN 
whitelist 
ON t1.mbr_mobile=whitelist.mbr_mobile




SELECT COUNT(1) FROM alg_prd.ads_report_feature_di
WHERE ds>0





--CREATE TABLE alg_prd_dev.ads_report_feature_di (
--  data_id STRING COMMENT 'data_id',
--  report_date STRING COMMENT '举报日期',
--  channel STRING COMMENT '渠道',
--  mbr_mobile STRING COMMENT '会员账号',
--  member_id STRING COMMENT '会员id',
--  mbr_level_name STRING COMMENT '会员等级',
--  rule_text STRING COMMENT '命中规则' ,
--  fr_cnt BIGINT COMMENT '历史冻结次数',
--  create_time STRING COMMENT '最新冻结时间',
--  expire_time STRING COMMENT '最新解冻时间',
--  fr_day STRING COMMENT '最新冻结天数',
--  ht_cnt BIGINT COMMENT '弹窗次数',
--  ht_create_time STRING COMMENT '最新弹窗时间',
--  if_white STRING COMMENT '是否在白名单',
--  etl_time datetime    COMMENT 'etl_time',
--  adb_time datetime    COMMENT 'adb_time'
--)COMMENT '举报会员特征'
--PARTITIONED BY (ds STRING) 