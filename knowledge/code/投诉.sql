--odps sql 
--********************************************************************--
--创建时间:2023-08-01 13:37:26
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.ts LIFECYCLE 4 AS

--SELECT COUNT(1) FROM  (

SELECT
 a.time,
 a.moblie,
 a.source,
 IF(c.mbr_id IS null,"否"，"是") AS "创建后7月31日前是否有消费"
FROM (
SELECT
 ds AS time,
 SUBSTRING(ds,1,8) AS ds ,
 moblie,
 source
FROM alg_prd_dev.ads_tousu_chap_1_7_df
GROUP BY  ds
,SUBSTRING(ds,1,8),
 moblie,
 source
) a  
LEFT JOIN 
(
SELECT  mbr_id
        ,mbr_mobile
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = 0
) b    
ON a.moblie = b.mbr_mobile 
LEFT JOIN 
(
SELECT  mbr_id,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds <= '20230731'
AND     mbr_id IS NOT NULL 
AND     pay_status = '2' --AND 
GROUP BY mbr_id,ds
HAVING sum(bill_origin_money) > 0
) c     
ON b.mbr_id = c.mbr_id
AND a.ds < c.ds
GROUP BY 
 a.time,
 a.moblie,
 a.source,
 IF(c.mbr_id IS null,"否"，"是")
ORDER BY 
 a.source
 --)