--odps sql 
--********************************************************************--
--创建时间:2022-09-15 10:08:10
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION(ds = '${bizdate}' ,source = 'lgbm_v2')
SELECT 
    ratio.store_code,
    ratio.dish_unicode,
    ratio.forecast_date,
    ratio.forecast_ratio * qty.forecast_qty as forecast_qty,
    'calc_log' as calc_log,
    'version' as version
FROM (
    SELECT 
        store_code,
        dish_unicode,
        dish_type_children_code,
        forecast_date,
        -- 归一化处理
        forecast_ratio / sum(forecast_ratio)over(partition by store_code,dish_type_children_code,forecast_date) as forecast_ratio
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di_test
    WHERE ds = '${bizdate}' 
    AND source = 'lgbm'
    union all
    SELECT 
        store_code,
        dish_unicode,
        dish_type_children_code,
        forecast_date,
        -- 归一化处理
        forecast_ratio / sum(forecast_ratio)over(partition by store_code,dish_type_children_code,forecast_date) as forecast_ratio
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di_test 
    WHERE ds = '${bizdate}' 
    AND source = 'lgbm_hmt'
    ) ratio 
-- 菜品分类销量数据
LEFT JOIN (
    SELECT
        store_code,
        dish_type_children_code,
        forecast_date,
        forecast_qty
    FROM alg_prd.dwd_forecast_dish_calssify_model_di
    WHERE ds = '${bizdate}'
    AND source='lgbm_v1'
    ) qty
ON ratio.store_code = qty.store_code
AND ratio.dish_type_children_code = qty.dish_type_children_code
AND ratio.forecast_date = qty.forecast_date 
;

