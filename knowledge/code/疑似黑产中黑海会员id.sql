--odps sql 
--********************************************************************--
--创建时间:2023-09-11 11:18:41
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- SELECT COUNT(*) FROM (

CREATE TABLE uat.heihaiheichan2 LIFECYCLE 1 AS 

--所有进入黑产的会员
SELECT a.mbr_mobile,b.mbr_level_name
 FROM (
SELECT
 mbr_mobile
FROM alg_prd.dws_anticheat_blackwhite_list_hi
 WHERE type = 'black' 
 AND ds <= '20230912'
 AND expire_time >= '20230912'
 GROUP BY mbr_mobile
) a  
JOIN 
(
SELECT  mbr_level_name,mbr_mobile
FROM    cmdm.dim_mbr_basic    --会员基础信息表
WHERE   ds = ${bizdate}
AND     mbr_level_code = "4"
AND     mbr_status_code = "0"
) b   
ON a.mbr_mobile = b.mbr_mobile

-- )



-- SELECT  *
-- FROM    cmdm.dim_mbr_basic    --会员基础信息表
-- WHERE   ds = ${bizdate}
-- AND     mbr_level_code = "4"
-- AND     mbr_status_code = "0"
-- AND mbr_mobile  IN ("18962326699","13255047333","18001590658")