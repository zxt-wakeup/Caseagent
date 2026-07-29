--odps sql 
--********************************************************************--
--创建时间:2023-08-15 17:35:07
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--INSERT OVERWRITE TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT
  '100668' AS store_code,
  '4567' AS category,
  '73274' AS dish_code,
  '0' AS type,
  '20230813' AS ds,
  'manual' AS source
;


SELECT *
FROM alg_prd.ods_black_list_day
WHERE ds > 20230101
  AND store_code = '100668'



SELECT *
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds = 20230813
  AND store_code = '100668'