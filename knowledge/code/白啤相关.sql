--odps sql 
--********************************************************************--
--创建时间:2023-05-15 09:19:18
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds = 20230513
  AND store_code = '103473'
  AND dish_code = '90001438'
;

SELECT *
FROM cmdm.dim_itm_dish 
WHERE ds = 20230514
 -- AND store_code = '103473'
  AND dish_code = '90001438'
;

SELECT *
FROM alg_prd.dws_new_dish_shelve_df
WHERE ds = 20230514
  AND dish_code = '90001438'
;


SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20230515
  AND model= 'final'
  AND calc_date_t = 0
  AND store_code = '108200'
;




