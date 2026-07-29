--odps sql 
--********************************************************************--
--创建时间:2023-07-03 13:49:07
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
FROM alg_prd.dws_new_dish_shelve_df
WHERE ds >= 20230620
  AND dish_code = '90001684'
  AND shop_name = '西安十一店'


SELECT  dish_code
        ,shop_id
        ,sx_effect_time --预计要卖的时间
FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
WHERE   ds = '${bizdate}'
AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
AND     market_foreign = 0 --国内
AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
ORDER BY sx_create_time DESC


SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
WHERE ds='${bizdate}'
  AND source='lgbm_new_dish'

  SELECT *
  FROM alg_prd.dws_new_dish_shelve_df
  WHERE ds = 20230702
;