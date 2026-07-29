--odps sql 
--********************************************************************--
--创建时间:2023-10-10 14:27:38
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT ds
      ,SUM(sale_quantity) AS "销量"
      ,SUM(real_qty)      AS "桌数"
      ,SUM(sale_quantity)/SUM(real_qty) AS "点击率"
FROM alg_prd.ods_forecast_dish_sale_statistics_di
WHERE ds > 20230901
  AND dish_unicode = '74080'
  AND store_code IN (SELECT store_code FROM cmdm.dim_pub_store_basic WHERE ds = 20231009 AND store_name LIKE '%西安%')
GROUP BY ds
ORDER BY ds
;