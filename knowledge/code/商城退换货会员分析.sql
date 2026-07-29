--odps sql 
--********************************************************************--
--创建时间:2024-03-25 10:36:03
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with basic AS (

--会员基本信息表
SELECT  mbr_id
        ,mbr_level_name
        ,NVL(mbr_discnt_name,'无') AS mbr_discnt_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = ${bizdate}
AND     mbr_level_code IN ('1','2','3','4')
-- AND     mbr_discnt_name IS NOT NULL 
),hl_30 AS (

--捞币换礼
SELECT 
mbr_id
,'捞币换礼' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 2 --购买券
AND 
source_code = '102' --捞币换礼 会员商城
AND 
change_reason LIKE '%代金券%'
AND 
create_time BETWEEN DATEADD(GETDATE(),-29,'dd') AND GETDATE()
GROUP BY mbr_id
-- HAVING  mbr_id = 'n-70524569057664'

),hl_60 AS (

SELECT 
mbr_id
,'捞币换礼' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 2 --购买券
AND 
source_code = '102' --捞币换礼 会员商城
AND 
change_reason LIKE '%代金券%'
AND 
create_time BETWEEN DATEADD(GETDATE(),-59,'dd') AND GETDATE()
GROUP BY mbr_id

),hl_90 AS (

SELECT 
mbr_id
,'捞币换礼' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 2 --购买券
AND 
source_code = '102' --捞币换礼 会员商城
AND 
change_reason LIKE '%代金券%'
AND 
create_time BETWEEN DATEADD(GETDATE(),-89,'dd') AND GETDATE()
GROUP BY mbr_id

),th_30 AS (
--捞币返还
SELECT 
mbr_id,
'捞币返还' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 1 --退券
AND 
source_code = '35' 
AND 
create_time BETWEEN DATEADD(GETDATE(),-29,'dd') AND GETDATE()
GROUP BY mbr_id

),th_60 AS (
--捞币返还
SELECT 
mbr_id,
'捞币返还' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 1 --退券
AND 
source_code = '35' 
AND 
create_time BETWEEN DATEADD(GETDATE(),-59,'dd') AND GETDATE()
GROUP BY mbr_id

),th_90 AS (
--捞币返还
SELECT 
mbr_id,
'捞币返还' AS tag
,COUNT(DISTINCT score_id) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds = ${bizdate}
AND 
change_type = 1 --退券
AND 
source_code = '35' 
AND 
create_time BETWEEN DATEADD(GETDATE(),-89,'dd') AND GETDATE()
GROUP BY mbr_id
)

,pos_30 AS (
SELECT  
mbr_id
,COUNT(DISTINCT a.pos_id) AS pos_cnt_30
,COUNT(DISTINCT a.store_code) AS store_cnt_30
,COUNT(DISTINCT b.city_name) AS pos_city_30
FROM    (
            SELECT  
                    mbr_id
                    ,store_code
                    ,pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds <= '${bizdate}'
            AND     ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-29,'dd'),'yyyymmdd')
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
        ) a
JOIN    (
            SELECT  
                    store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
)

,pos_7 AS (
SELECT  
mbr_id
,COUNT(DISTINCT a.pos_id) AS pos_cnt_7
,COUNT(DISTINCT a.store_code) AS store_cnt_7
,COUNT(DISTINCT b.city_name) AS pos_city_7
FROM    (
            SELECT  
                    mbr_id
                    ,store_code
                    ,pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds <= '${bizdate}'
            AND     ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd')
            AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
        ) a
JOIN    (
            SELECT  
                    store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
)

,device_30 AS (
SELECT  login_id AS mbr_id
        ,COUNT(DISTINCT device_id) AS device_cnt
FROM    (
            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.header.device_model'),"_",NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id'))) AS device_id
                    ,GET_JSON_OBJECT(value,'$.user.user_unique_id') AS login_id
                    ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.system_name') AS all_platform
                    ,NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) AS track_signup_original_id
                    ,GET_JSON_OBJECT(value,'$.params.loc_city_id') AS city
            FROM    udi.src_emr_events_di
            WHERE   (
                        CONCAT(ys,ms,ds) = '${today}'
                        OR      CONCAT(ys,ms,ds) = TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")
            )
            AND     TO_CHAR(
                    CAST(FROM_UNIXTIME(CAST(CAST(GET_JSON_OBJECT(value,'$.local_time_ms') AS BIGINT) / 1000 AS BIGINT)) AS DATETIME)
            ,"yyyymmdd") = "${today}"
            AND     NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.user.user_unique_id') IS NOT NULL
        ) 
WHERE  all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
GROUP BY login_id
HAVING (login_id IS NOT NULL AND login_id != '')
)

SELECT 
basic.mbr_id
,basic.mbr_level_name
,basic.mbr_discnt_name
,nvl(hl_30.cnt,0) AS hl_30_cnt
,nvl(th_30.cnt,0) AS th_30_cnt
,nvl(hl_60.cnt,0) AS hl_60_cnt
,nvl(th_60.cnt,0) AS th_60_cnt
,nvl(hl_90.cnt,0) AS hl_90_cnt
,nvl(th_90.cnt,0) AS th_90_cnt
,nvl(pos_30.pos_cnt_30,0) AS pos_cnt_30
,nvl(pos_30.store_cnt_30,0) AS store_cnt_30
,nvl(pos_30.pos_city_30,0) AS pos_city_30
,nvl(pos_7.pos_cnt_7,0) AS pos_cnt_7
,nvl(pos_7.store_cnt_7,0) AS store_cnt_7
,nvl(pos_7.pos_city_7,0) AS pos_city_7
,nvl(device_30.device_cnt,0) AS device_cnt
FROM 
basic
LEFT JOIN 
hl_30
ON basic.mbr_id = hl_30.mbr_id
LEFT JOIN 
th_30
ON basic.mbr_id = th_30.mbr_id

LEFT JOIN 
hl_60
ON basic.mbr_id = hl_60.mbr_id
LEFT JOIN 
th_60
ON basic.mbr_id = th_60.mbr_id

LEFT JOIN 
hl_90
ON basic.mbr_id = hl_90.mbr_id
LEFT JOIN 
th_90
ON basic.mbr_id = th_90.mbr_id

LEFT JOIN 
pos_30
ON basic.mbr_id = pos_30.mbr_id

LEFT JOIN 
pos_7
ON basic.mbr_id = pos_7.mbr_id

LEFT JOIN 
device_30
ON basic.mbr_id = device_30.mbr_id


WHERE  hl_30.cnt>=5 OR th_30.cnt>=5 OR hl_30.cnt>=10 OR th_30.cnt>=10














-- SELECT  count(DISTINCT mbr_id)  AS cnt
-- FROM    cmdm.dim_mbr_basic
-- WHERE   ds = ${bizdate}
-- AND     mbr_level_code IN ('1','2','3','4')
-- -- GROUP BY mbr_id

-- SELECT  count(DISTINCT mbr_id)  AS cnt
-- FROM    cmdm.dim_mbr_basic
-- WHERE   ds = ${bizdate}
-- AND     mbr_level_code = 4


-- SELECT  mbr_id
--         ,pay_score
--         ,pay_money
-- FROM    edw_prd.dwd_himall_order_df
-- WHERE   ds = ${bizdate}
-- -- AND     is_after_sale = 0


-- SELECT  DISTINCT source
-- FROM    edw_prd.dwd_himall_order_df
-- WHERE   ds = ${bizdate}




-- SELECT 
-- *
-- FROM 
-- edw_prd.dwd_mbr_score_detail_df
-- WHERE 
-- ds = ${bizdate}
-- AND 
-- change_type = 1
-- AND 
-- create_time >='2023-05-08 00:00:00'
-- -- AND 
-- -- source_code = '102' --会员商城兑换券
-- AND 
-- source_code = '35' 
-- -- AND 
-- -- change_reason LIKE '%代金券%'