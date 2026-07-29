--odps sql 
--********************************************************************--
--创建时间:2023-05-31 09:14:36
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--由于虚拟号顾客不能排号，但可以进行注册和消费，需要导一下以下号码开头的会员手机号和消费次数。
--"162","165","167","1700","1701","1702","1703","1705","1706","1707","1708","1709","171"

--DROP TABLE uat.xuni_moblie_pos_cnt

CREATE TABLE uat.xuni_moblie_pos_cnt LIFECYCLE 3 AS


SELECT 
a.mbr_mobile
,COUNT(a.mbr_id) AS pos_cnt
FROM 
(
SELECT
mbr_id
,mbr_mobile
--,mbr_level_code,reg_time,reg_channel,nvl(mbr_discnt_name,"") AS mbr_discnt_name
FROM
cmdm.dim_mbr_basic
WHERE ds=MAX_PT("cmdm.dim_mbr_basic")
AND 
(
mbr_mobile LIKE '162%' 
OR mbr_mobile LIKE '165%'
OR mbr_mobile LIKE '167%'
OR mbr_mobile LIKE '1700%'
OR mbr_mobile LIKE '1701%'
OR mbr_mobile LIKE '1702%'
OR mbr_mobile LIKE '1703%'
OR mbr_mobile LIKE '1705%'
OR mbr_mobile LIKE '1706%'
OR mbr_mobile LIKE '1707%'
OR mbr_mobile LIKE '1708%'
OR mbr_mobile LIKE '1709%'
OR mbr_mobile LIKE '171%'
) 
) a
LEFT OUTER JOIN 
(
SELECT 
mbr_id
,ds
FROM 
edw_prd.dwd_trd_pos_bill_di
WHERE 
ds <= '${bizdate}'
AND 
DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(ds,'yyyymmdd') ,'yyyy') <= 3
) b   
ON a.mbr_id = b.mbr_id
GROUP BY a.mbr_mobile
ORDER BY pos_cnt DESC ;