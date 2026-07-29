--odps sql 
--********************************************************************--
--创建时间:2024-12-05 14:19:48
--创建者:李泰航-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with mobile_change as 
(
SELECT
member_id,max(gmt_create) 改绑时间,
sum(case when replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd") then 1 else 0 end) 30days_change
FROM udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE' 
and status=0
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-360,'dd'),"yyyymmdd")
GROUP BY member_id
)

SELECT * from mobile_change limit 10


SELECT COUNT(*) from(
-- 第几次改绑
SELECT *, rank() OVER(PARTITION BY member_id ORDER BY gmt_create ASC) AS 历史第几次改绑
from udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE'
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
)
-- WHERE 第几次改绑>1
-- TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
-- ds = '${bizdate}'




-- 近两个月有改绑的会员
SELECT DISTINCT member_id
from udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE'
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")



WITH member_info AS (
    SELECT *
    FROM cmdm.dim_mbr_basic
    WHERE ds = '${bizdate}'
    and  mbr_status_code = 0
)

mbr_belong AS(
    select mbr_id, belong_store_name from edw_prd.dws_mbr_belong_df
    where ds = ${bizdate}
),
------------------------------------------------------------------------------------------------------------

-- 会员-最新变更时间
WITH RecentChange AS (
    SELECT
        member_id,
        MAX(gmt_create) AS recent_change_date
    FROM
        udi.ods_mbr_member_opt_log_df
    WHERE
        ds = '${bizdate}' AND
        replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd") AND
        subject = 'PHONE' AND
        status = 0
    GROUP BY
        member_id
),
-- 会员-历史变更次数
ChangeCounts AS (
    SELECT
        member_id,
        COUNT(*) AS total_changes
    FROM
        udi.ods_mbr_member_opt_log_df
    WHERE
        ds = '${bizdate}' AND
        subject = 'PHONE' AND
        status = 0
    GROUP BY
        member_id
),
-- 会员-等级
member_info AS (
    SELECT mbr_id, mbr_level_code, mbr_level_name, reg_time
    FROM cmdm.dim_mbr_basic
    WHERE ds = '${bizdate}'
    and  mbr_status_code = 0
),
-- 会员-所属城市
mbr_belong AS(
    select mbr_id, belong_store_name from edw_prd.dws_mbr_belong_df
    where ds = ${bizdate}
)

SELECT
    m.member_id AS 会员ID,
    m.gmt_create AS 改绑时间,
    ENCRYPT_DECRYPT(m.value_before,'decrypt')  AS 改绑前手机号,
    ENCRYPT_DECRYPT(m.value_after,'decrypt') AS 改绑后手机号,
    c.total_changes AS 历史改绑次数,
    mi.mbr_level_code AS 会员等级码,
    mi.mbr_level_name AS 会员等级名称,
    mi.reg_time AS 注册时间,
    mb.belong_store_name AS 归属门店
FROM
    udi.ods_mbr_member_opt_log_df m
JOIN
    RecentChange rc ON m.member_id = rc.member_id AND m.gmt_create = rc.recent_change_date
JOIN
    ChangeCounts c ON m.member_id = c.member_id
JOIN 
    member_info mi ON m.member_id = mi.mbr_id
JOIN 
    mbr_belong mb ON m.member_id = mb.mbr_id
WHERE
    ds = '${bizdate}' AND
    replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd") AND
    m.subject = 'PHONE' AND
    m.status = 0


-- 最终输出
mbr_change_mobile_60days AS (
    SELECT
        m.member_id AS 会员ID,
        m.gmt_create AS 改绑时间,
        ENCRYPT_DECRYPT(m.value_before,'decrypt')  AS 改绑前手机号,
        ENCRYPT_DECRYPT(m.value_after,'decrypt') AS 改绑后手机号,
        c.total_changes AS 历史改绑次数,
        mi.mbr_level_code AS 会员等级码,
        mi.mbr_level_name AS 会员等级名称,
        mi.reg_time AS 注册时间
    FROM
        udi.ods_mbr_member_opt_log_df m
    JOIN
        RecentChange rc ON m.member_id = rc.member_id AND m.gmt_create = rc.recent_change_date
    JOIN
        ChangeCounts c ON m.member_id = c.member_id
    JOIN 
        member_info mi ON m.member_id = mi.mbr_id
    WHERE
        ds = '${bizdate}' AND
        replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd") AND
        m.subject = 'PHONE' AND
        m.status = 0
)
