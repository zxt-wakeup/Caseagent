--odps sql 
--********************************************************************--
--创建时间:2023-07-17 13:37:07
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.j8 LIFECYCLE 1 AS 

--7月黑海降级,降级拿前3天的数据
WITH jj AS (
--SELECT COUNT(1) FROM (
SELECT 
*
FROM(
    SELECT t_new.mbr_id -- 会员id
            ,(CASE 
                WHEN t_new.mbr_level_name = '红海' AND t_old.mbr_level_name = '黑海' THEN '黑海降级红海'
                WHEN t_new.mbr_level_name = '银海' AND t_old.mbr_level_name = '黑海' THEN '黑海降级银海'
                WHEN t_new.mbr_level_name = '金海' AND t_old.mbr_level_name = '黑海' THEN '黑海降级金海'
                WHEN t_new.mbr_level_name = '红海' AND t_old.mbr_level_name = '金海' THEN '金海降级红海'
                WHEN t_new.mbr_level_name = '银海' AND t_old.mbr_level_name = '金海' THEN '金海降级银海'
                WHEN t_new.mbr_level_name = '红海' AND t_old.mbr_level_name = '银海' THEN '银海降级红海'
            END) AS change_type
    FROM(
        SELECT mbr_id,mbr_mobile
                ,mbr_level_name
        FROM cmdm.dim_mbr_basic 
        WHERE ds = '20230701'
        AND mbr_status_code = '0'
    ) t_new 
    LEFT OUTER JOIN(
        SELECT mbr_id
                ,mbr_level_name
        FROM cmdm.dim_mbr_basic 
        WHERE ds = '20230628'  
        AND mbr_status_code = '0'  
    )t_old
    ON t_new.mbr_id = t_old.mbr_id
) temp
WHERE change_type IS NOT NULL 
AND change_type LIKE  '黑海%'
--)
)
, cur AS (
SELECT 
mbr_id
,cur_growth
,overdue_growth_next1m
FROM 
edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
WHERE ds = '${bizdate}'
) 
, pos_30 AS (
SELECT  mbr_id
        ,COUNT(1) AS pos_cnt
        ,COUNT(DISTINCT city_name) AS pos_city_cnt
        ,max(bill_time) as last_pos_time
FROM    (
SELECT 
mbr_id
,store_code
,bill_time
FROM 
edw_prd.dwd_trd_pos_bill_di --pos账单表
WHERE ds < '${bizdate}' AND ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd') 
        ) a
JOIN    (
            SELECT  pos_store_id
                    ,store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
)
,mbr AS (
SELECT mbr_id
,mbr_mobile
,mbr_level_name
FROM cmdm.dim_mbr_basic 
WHERE ds = MAX_PT("cmdm.dim_mbr_basic ")
AND mbr_status_code = '0'
)
,fr AS (
        select mbr_id
        from alg_prd.dws_anticheat_rule_status_hf where ds=max_pt("alg_prd.dws_anticheat_rule_status_hf")
        and expire_time>GETDATE() and create_time<GETDATE()
)
,if_pos_7 AS (
SELECT 
mbr_id
FROM 
edw_prd.dwd_trd_pos_bill_di --pos账单表
WHERE ds BETWEEN "20230701" AND "20230731"
AND mbr_id IS NOT NULL 
AND mbr_id != ""
GROUP BY mbr_id
)
,if_pos_1_6 AS (
SELECT 
mbr_id
FROM 
edw_prd.dwd_trd_pos_bill_di --pos账单表
WHERE ds BETWEEN "20230101" AND "20230630"
AND mbr_id IS NOT NULL 
AND mbr_id != ""
GROUP BY mbr_id   
)
,if_pos_before AS (
SELECT 
mbr_id
FROM 
edw_prd.dwd_trd_pos_bill_di --pos账单表
WHERE ds <= "20230101"
AND mbr_id IS NOT NULL 
AND mbr_id != ""
GROUP BY mbr_id   
)

--6月会员等级是黑海，7月1日降级的数据，字段：当前会员等级，当前成长值，近30天消费次数，近30天消费城市数
SELECT 
*
FROM 
(
SELECT 
jj.mbr_id
,mbr.mbr_mobile
,mbr.mbr_level_name
,cur.cur_growth
,pos_30.pos_cnt
,pos_30.pos_city_cnt
,pos_30.last_pos_time
,IF(fr.mbr_id IS null ,'正常','冻结' ) AS status
,IF(if_pos_7.mbr_id IS NULL ,'0','1') AS if_pos_7
,IF(if_pos_1_6.mbr_id IS NULL ,'0','1') AS if_pos_1_6
,IF(if_pos_before.mbr_id IS NULL ,'0','1') AS if_pos_before
from
jj
LEFT JOIN 
mbr
ON jj.mbr_id = mbr.mbr_id
LEFT JOIN 
cur
ON jj.mbr_id = cur.mbr_id
LEFT JOIN      
pos_30
ON jj.mbr_id = pos_30.mbr_id
LEFT JOIN 
fr
ON jj.mbr_id = fr.mbr_id 
LEFT JOIN 
if_pos_7
ON jj.mbr_id = if_pos_7.mbr_id
LEFT JOIN 
if_pos_1_6
ON jj.mbr_id = if_pos_1_6.mbr_id 
LEFT JOIN 
if_pos_before
ON jj.mbr_id = if_pos_before.mbr_id  
)


--SELECT COUNT(1) FROM (
----8月1日要降级的黑海和金海数据，字段与①一致
--SELECT   
--a.mbr_id
--,a.mbr_mobile
--,a.mbr_level_name
--,a.cur_growth
--,a.remain_score
--,a.type
--,pos_30.pos_cnt
--,pos_30.pos_city_cnt
--,pos_30.last_pos_time
--,IF(fr.mbr_id IS null ,'正常','冻结' ) AS status
--FROM     
--(
--SELECT
--cur.mbr_id
--,mbr.mbr_mobile
--,mbr.mbr_level_name
--,cur_growth
--,cur_growth-overdue_growth_next1m AS remain_score
--,CASE WHEN mbr.mbr_level_name = '黑海' AND  cur_growth-overdue_growth_next1m < 12000 THEN '黑海降级（潜在）'
--      WHEN mbr.mbr_level_name = '金海' AND  cur_growth-overdue_growth_next1m < 6000  THEN '金海降级（潜在）'
--      ELSE '其它'
--      END AS type
--FROM 
--cur
--LEFT JOIN
--mbr
--ON cur.mbr_id = mbr.mbr_id
--) a  
--LEFT JOIN     
--pos_30
--ON a.mbr_id = pos_30.mbr_id
--LEFT JOIN
--fr
--ON a.mbr_id = fr.mbr_id 
--WHERE a.type != '其它'
--AND a.mbr_id NOT IN (SELECT mbr_id FROM jj)
--) WHERE type LIKE "%黑海%"








--UNION 
--
--SELECT '202306' AS adb_month
--        ,change_type
--        ,COUNT(mbr_id) AS total_change_nums
--FROM(
--    SELECT mbr_id
--            ,(CASE
--                WHEN MAX(mbr_level_code) = 2 AND MIN(mbr_level_code) = 1 THEN '红海升级银海'
--                WHEN MAX(mbr_level_code) = 3 AND MIN(mbr_level_code) = 1 THEN '红海升级金海'
--                WHEN MAX(mbr_level_code) = 4 AND MIN(mbr_level_code) = 1 THEN '红海升级黑海'
--                WHEN MAX(mbr_level_code) = 3 AND MIN(mbr_level_code) = 2 THEN '银海升级金海'
--                WHEN MAX(mbr_level_code) = 4 AND MIN(mbr_level_code) = 2 THEN '银海升级黑海'
--                WHEN MAX(mbr_level_code) = 4 AND MIN(mbr_level_code) = 3 THEN '金海升级黑海'
--                ELSE NULL
--            END) AS change_type
--    FROM cmdm.dim_mbr_basic 
--    WHERE ds >= '20230531' and ds <= '20230629'
--        AND mbr_status_code = '0' 
--    GROUP BY mbr_id 
--)temp 
--WHERE change_type IS NOT NULL 
--GROUP BY change_type





--0701前黑海数目
SELECT COUNT(*) FROM (
SELECT mbr_id,mbr_mobile
        ,mbr_level_name
FROM cmdm.dim_mbr_basic 
WHERE ds = '20230628'
AND mbr_status_code = '0'
AND  mbr_level_name = "黑海"
)a
JOIN 
(
--上海会员数目
SELECT  mbr_id
--,belong_store_name
,belong_city_name
--,belong_province_name
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = '${bizdate}'
AND belong_city_name = "上海市"
) b
ON a.mbr_id =b.mbr_id