--odps sql 
--********************************************************************--
--创建时间:2023-11-27 18:13:29
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH block AS (

--近半年黑名单会员
SELECT
mbr_id
FROM alg_prd.dws_anticheat_blackwhite_list_hi
WHERE type = 'black' 
AND ds >= '20230508'
GROUP BY mbr_id

)
,fr AS (

--被冻结过的
SELECT
key AS mbr_id
from alg_prd.dws_anticheat_rule_hi 
where 
ds >= '20230508' 
AND 
rule_code LIKE '%fr%'
GROUP BY key

)
,dh AS (

--CASE WHEN source_code=105 THEN '捞币扣减-pad商城' WHEN source_code=102 THEN '捞币换礼-微信小程序' END 
SELECT 
mbr_id
,tag
,CAST( cnt AS BIGINT )
FROM 
(
SELECT 
mbr_id,
'pad商城兑换劵' AS tag
,concat_ws(',', REGEXP_EXTRACT_ALL(change_reason,'代金券,兑换数量：(\\d+)')) 
,cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
LATERAL VIEW explode(split(concat_ws(',', REGEXP_EXTRACT_ALL(change_reason,'代金券,兑换数量：(\\d+)')),',')) tmp as cnt
WHERE 
ds='20231126'
AND 
change_type = 2
AND 
source_code = '105' --pad商城兑换
AND 
create_time >='2023-05-08 00:00:00'
AND 
change_reason LIKE '%代金券%'
)
WHERE cnt <=100

UNION 

SELECT 
mbr_id,
'微信小程序' AS tag,
COUNT(1) AS cnt
FROM 
edw_prd.dwd_mbr_score_detail_df
WHERE 
ds='20231126'
AND 
change_type = 2
AND 
create_time >='2023-05-08 00:00:00'
AND 
source_code = '102' --会员商城兑换券
AND 
change_reason LIKE '%代金券%'
GROUP BY mbr_id

)
SELECT 
tag
,COUNT(DISTINCT block.mbr_id) AS bcnt
,SUM(cnt) AS ds
,COUNT(DISTINCT fr.mbr_id) AS fcnt
FROM 
dh
JOIN
block
ON dh.mbr_id = block.mbr_id
LEFT join
fr
ON dh.mbr_id = fr.mbr_id
GROUP BY tag




-- SELECT 
-- *
-- FROM 
-- edw_prd.dwd_mbr_score_detail_df
-- WHERE 
-- ds='20231126'
-- AND 
-- change_type = 2
-- AND 
-- create_time >='2023-05-08 00:00:00'
-- AND 
-- source_code = '102' --会员商城兑换券
