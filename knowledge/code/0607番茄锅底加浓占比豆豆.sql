--odps sql 
--********************************************************************--
--创建时间:2023-06-07 15:19:56
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT ds,dish_unicode,qty_hj,SUM(IF(practice_all = '加浓',qty_dx,0)) AS jn
FROM alg_prd.ads_pot_dish_month_ratio_di
WHERE ds >= 20230606
  AND store_code = '103473'
  AND dish_unicode IN ('71032','71034','71033')
GROUP BY ds,dish_unicode,qty_hj
;