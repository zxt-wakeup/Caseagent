--odps sql 
--********************************************************************--
--创建时间:2023-01-31 14:46:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT COUNT(1),COUNT(DISTINCT store_code),COUNT(DISTINCT store_code || dish_unicode)
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds = 20230130
AND model='final'
;

SELECT COUNT(1),COUNT(DISTINCT store_code || dish_unicode),COUNT(DISTINCT store_code)
FROM cmdm.dim_itm_dish
WHERE ds = 20230130
AND is_sale = 'Y'
AND is_delete = 'N'
;
