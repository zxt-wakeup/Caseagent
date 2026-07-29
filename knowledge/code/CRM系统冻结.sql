--odps sql 
--********************************************************************--
--创建时间:2023-07-25 16:06:56
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH fr AS (
SELECT 
member_id
,mobile
,code
,gmt_create
FROM 
udi.src_mbr_black_record_hf
WHERE 
ds=20230724
AND 
SUBSTRING(code,1,2)  = 'fr'
--AND mobile = 17636630081
)
SELECT 
*
FROM 
(SELECT * FROM fr WHERE code = "fr009999")
a 
JOIN
(SELECT * FROM fr WHERE code NOT IN ("fr010001","fr009999") ) b 
ON a.member_id = b.member_id