--odps sql 
--********************************************************************--
--创建时间:2023-06-26 09:23:19
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
a.store_name
,b.mbr_level_name
,sum(IF(pos_cnt=1,1,0)) as pos_1
,sum(IF(pos_cnt=2,1,0)) as pos_2
,sum(IF(pos_cnt>=3,1,0)) AS pos_3
FROM 
(
SELECT  
store_name,mbr_id，COUNT(*) AS pos_cnt
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds <= '20230631'
AND     ds >= '20230401'
AND     mbr_id IS NOT NULL
AND     pay_status = '2'
AND     store_type = '大陆'
GROUP BY store_name,mbr_id
) a 
JOIN 
(
SELECT
mbr_id
,mbr_level_name
FROM
cmdm.dim_mbr_basic
WHERE ds=MAX_PT("cmdm.dim_mbr_basic")
AND mbr_status_code = '0'
) b    
ON a.mbr_id = b.mbr_id
GROUP BY a.store_name
,b.mbr_level_name