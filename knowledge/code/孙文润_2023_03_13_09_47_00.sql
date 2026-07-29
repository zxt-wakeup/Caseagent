--odps sql 
--********************************************************************--
--创建时间:2023-03-13 09:47:01
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

4030061，北京二十六店
90001204

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20230309
  AND model = 'final'
  AND store_code = '101139'
  AND dish_code = '90001204'

  --AND calc_date_t=0
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_model_di
WHERE ds = 20230309
  AND source = 'pocket'
  AND store_code = '101139'
  AND dish_unicode = '1002074'
  --AND dish_code = '90001204'
  ;


SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds >= 20230310
  AND model = 'final'
  AND store_code = '101139'
  AND dish_code = '90001204'

  --AND calc_date_t=0
;

SELECT *
FROM alg_prd.dws_forecast_hh_dish_sale_evaluation_di
WHERE model = 'final'
  AND ds=20230310
  ;

