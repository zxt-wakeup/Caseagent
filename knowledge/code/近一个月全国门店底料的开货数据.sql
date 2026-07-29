--odps sql 
--********************************************************************--
--创建时间:2023-04-24 13:40:54
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


CREATE TABLE IF NOT EXISTS uat.ly202304242  LIFECYCLE 3 AS 
--近一个月 全国门店 底料 的开货数据
SELECT 
shop_name
,a.material_code
,material_name
--,material_unit
--,change_amount
--,old_amount
--,new_amount
--,change_type_name
--,create_time
,category_name
FROM 
(
SELECT
shop_name
,material_name
,material_unit
,change_amount
,old_amount
,new_amount
,change_type_name
,create_time
,material_code
FROM 
udi.ods_chain_scm_material_change_record_df --库存流水明细表
WHERE ds = ${bizdate}
AND change_type = 'ADD_ORDER_GOODS'
AND 
create_time BETWEEN '2023-03-24 00:00:00' AND '2023-04-24 00:00:00'
) a
JOIN 
(
SELECT 
material_code
,category_name
FROM 
udi.ods_chain_scm_material_category_rel_df --物料分类表
WHERE ds = ${bizdate}
AND category_id = 11501
) b 
WHERE b.material_code = a.material_code
GROUP BY shop_name
,material_name
,category_name
,a.material_code
ORDER BY shop_name,material_name;



SELECT * FROM uat.ly202304242;