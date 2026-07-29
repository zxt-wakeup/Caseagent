--odps sql 
--********************************************************************--
--创建时间:2022-08-30 10:04:17
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dws_forecast_region_dish_classify_result_di PARTITION (ds = '${bizdate}')
SELECT 
    store_code,
    forecast_date,
    time_region,
    dish_type_children_code,
    salequantity,
    '' as calc_log,
    '' as version,
    source,
    GETDATE()
FROM alg_prd.dwd_forecast_region_dish_classify_model_di 
WHERE ds = '${bizdate}'
AND source = 'lgbm'