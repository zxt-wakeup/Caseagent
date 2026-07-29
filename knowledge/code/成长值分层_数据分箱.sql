--odps sql 
--********************************************************************--
--创建时间:2023-06-07 17:57:23
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



-- level_234 成长值：15000+ 14500 每隔500一个层 会员数

SELECT 
a.lebal
,b.mbr_level_name
,COUNT(a.mbr_id)
,jg 
FROM 
(
SELECT 
mbr_id
,int(cur_growth/500) AS jg 
,CONCAT(int(cur_growth/500) * 500,"-",(int(cur_growth/500)+1)*500) AS lebal 
--c str(c*500)+"-"+str((c+1)*500)
FROM 
edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
WHERE ds = '${bizdate}'
) a   
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_level_code IN ( '4','3','2' )
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.lebal,b.mbr_level_name,jg 
ORDER BY b.mbr_level_name , jg 

--转二维表
SELECT 
lebal
,CASE WHEN jg = 0 AND mbr_level_name = '金海' THEN COUNT(a.mbr_id) END AS "金海"
--a.lebal
--,b.mbr_level_name
--,COUNT(a.mbr_id)
--,jg 
FROM 
(
SELECT 
mbr_id
,int(cur_growth/500) AS jg 
,CONCAT(int(cur_growth/500) * 500,"-",(int(cur_growth/500)+1)*500) AS lebal 
--c str(c*500)+"-"+str((c+1)*500)
FROM 
edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
WHERE ds = '${bizdate}'
) a   
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_level_code IN ( '4','3','2' )
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.lebal,b.mbr_level_name,jg 
ORDER BY b.mbr_level_name , jg 