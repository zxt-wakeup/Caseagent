--odps sql 
--********************************************************************--
--创建时间:2023-03-21 09:36:58
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  *
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds <= ${bizdate} 
AND ds >= '20230101'
AND is_delete = 'N'
AND store_name = '北京十四店'
AND dish_name LIKE '%酸奶%';


SELECT  store_code,store_name
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate} 
GROUP BY store_code,store_name;