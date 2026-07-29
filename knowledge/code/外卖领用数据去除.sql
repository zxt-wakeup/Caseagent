--odps sql 
--********************************************************************--
--创建时间:2023-03-08 09:46:14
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
FROM alg_prd_dev.ads_material_recommend_num_di
WHERE ds = 20230306
;


SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum
 FROM alg_prd_dev.ads_material_recommend_num_di
 WHERE ds = 'result' 
 ;


SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result' 
 ;


 SELECT distinct dish_type_children_code
 FROM alg_prd.dwd_forecast_hh_dish_classify_model_di
 WHERE ds='20230306'
   AND source='lgbm'


 SELECT *
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result' 
 ;