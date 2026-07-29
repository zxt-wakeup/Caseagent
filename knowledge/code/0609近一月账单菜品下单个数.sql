--odps sql 
--********************************************************************--
--创建时间:2023-06-09 13:34:04
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS 
(SELECT pos_id,count(distinct dish_name) AS gs
FROM edw_prd.dwd_trd_order_di
WHERE ds >= 20230509
  AND dish_type = '1'
GROUP BY pos_id)
SELECT gs,count(1)
FROM tb
group by gs
;
WITH tb AS 
(SELECT pos_id,count(1) AS gs
FROM edw_prd.dwd_trd_order_di
WHERE ds >= 20230509
  AND dish_type = '1'
GROUP BY pos_id)
SELECT gs,count(1)
FROM tb
group by gs
;
SELECT count(distinct pos_id || dish_name) AS gs,count(distinct pos_id)
FROM edw_prd.dwd_trd_order_di
WHERE ds >= 20230509
  AND dish_type = '1'
  ;
SELECT count(1) AS gs,count(distinct pos_id)
FROM edw_prd.dwd_trd_order_di
WHERE ds >= 20230509
  AND dish_type = '1'
  ;