--odps sql 
--********************************************************************--
--创建时间:2023-06-30 09:54:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT store_code
      ,store_name
      ,dish_code
      ,dish_name
      ,SUM(sale_quantity)
      ,SUM(retreat_quantity)
FROM edw_prd.dws_trd_dish_sale_shop_di
WHERE ds >= '20230531'
  AND store_name = '北京三十九店'
GROUP BY store_code
      ,store_name
      ,dish_code
      ,dish_name
;