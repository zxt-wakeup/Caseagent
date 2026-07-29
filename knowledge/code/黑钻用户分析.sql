--odps sql 
--********************************************************************--
--创建时间:2023-08-14 13:31:04
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--CREATE TABLE uat.hz LIFECYCLE 1 AS

WITH mbr AS (
SELECT  mbr_id,mbr_mobile,nick_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = "20230801"
AND     mbr_status_code = '0'
AND     mbr_level_code = "4"
--AND mbr_mobile = "18713048657"
)

,day AS (
--成为黑海的天数
SELECT 
mbr_id
,MAX(ds)
,DATEDIFF(TO_DATE("20230801","yyyymmdd"),TO_DATE(MAX(ds),"yyyymmdd"),"dd") AS day
FROM 
(
SELECT  mbr_id
        ,mbr_level_code
        ,mbr_level_name
        ,ds
        ,LAG(mbr_level_code,1) OVER (PARTITION BY mbr_id ORDER BY ds ) AS before_1
        ,LAG(ds,1) OVER (PARTITION BY mbr_id ORDER BY ds ) AS before_ds
FROM    cmdm.dim_mbr_basic
WHERE   ds > 0
AND     mbr_status_code = '0'
AND     mbr_level_code IN ("1","2","3","4")
AND     mbr_id IN (SELECT mbr_id FROM mbr)
)
WHERE (before_1 != "4" OR before_1 IS NULL) AND mbr_level_code = "4"
GROUP BY mbr_id)

,complain as (
SELECT 
	member_id AS mbr_id,					--会员id
	malice_complaint_frequency	--最近一年恶意投诉次数
FROM alg_prd.dwd_anticheat_member_complaint_frequency_hh_df
WHERE ds = MAX_PT("alg_prd.dwd_anticheat_member_complaint_frequency_hh_df")
AND member_id IS NOT NULL AND member_id IN (SELECT mbr_id FROM mbr))

,block as (
SELECT  key AS mbr_id
FROM    alg_prd.dws_anticheat_rule_hi --找黑产
WHERE   type = 'mbr'
AND     ds >= '20230508'
AND     SUBSTRING(rule_code,1,2) IN ('fr','bn')
AND     key IN (SELECT mbr_id FROM mbr)
AND     execute_code = '1'
GROUP BY key)

,growth as(
SELECT 
mbr_id,cur_growth
FROM 
edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
WHERE ds = MAX_PT ("edw_prd.dws_mbr_score_growth_df")
)

,pos as (
SELECT  mbr_id
        ,sum(actual_bill_money) as actual_bill_money --实付
        ,sum(receivable_money) as receivable_money --应付
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20220813'
AND     ds >= '20230813'
AND     mbr_id IN (SELECT mbr_id FROM mbr)
GROUP BY mbr_id)

,jy as(
SELECT 
mbr_id
,pos_cnt
FROM 
(
SELECT 
mbr_id
,store_name
,pos_cnt
,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY pos_cnt DESC) AS rn
FROM (
SELECT  mbr_id
        ,store_name
        ,COUNT(*) AS pos_cnt
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230701'
AND     ds >= '20230801'
AND     mbr_id IS NOT NULL  --IN (SELECT mbr_id FROM mbr)
GROUP BY mbr_id,store_name)
)WHERE rn=1)

SELECT 
mbr.mbr_mobile AS 用户手机号
,mbr.nick_name AS 昵称
,growth.cur_growth AS 当前成长值
,nvl(pos.actual_bill_money,0)  AS 365天内交易额实付 
,nvl(pos.receivable_money,0) AS 365天内交易额应付 
,nvl(jy.pos_cnt,0) AS 近1个月内在单店交易频次
,IF(block.mbr_id IS NOT NULL , "是" , "否") AS 是否是黑产
,nvl(complain.malice_complaint_frequency,0) AS 恶意客诉次数
,day.day AS 成为黑海天数
FROM 
mbr
LEFT JOIN
growth
ON mbr.mbr_id = growth.mbr_id
LEFT JOIN
pos
ON mbr.mbr_id = pos.mbr_id
LEFT JOIN
jy
ON mbr.mbr_id = jy.mbr_id
LEFT JOIN
block
ON mbr.mbr_id = block.mbr_id
LEFT JOIN
complain
ON mbr.mbr_id = complain.mbr_id
LEFT JOIN
day
ON mbr.mbr_id = day.mbr_id