--odps sql 
--********************************************************************--
--创建时间:2023-01-13 11:12:44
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
FROM alg_prd.ads_forecast_dish_calssify_evaluation_di
WHERE model = 'lgbm'
AND ds = 20230113
AND store_Code = '118051'


SELECT *
    FROM alg_prd.dwd_forecast_dish_calssify_model_di
    --WHERE ds >= '${start}' AND     ds < '${bizdate}'
    WHERE ds =  '${bizdate}' 
    AND source IN ('lgbm')
AND store_Code = '118051'


SELECT *
    FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di
WHERE ds = 20230112
AND store_Code = '118051'

SELECT *
    FROM alg_prd.dwd_forecast_dish_calssify_features_di
WHERE ds = 20230112
AND store_Code in ('118051','118145')
AND type = '1301'


SELECT *
    FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
WHERE ds = 20230112
AND store_Code = '118145'
AND dish_type_children_code = '1301'




SELECT *
FROM alg_prd.ads_forecast_table_evaluation_di
where ds=20230109
AND model='final'

SELECT *
FROM alg_prd.dws_forecast_table_result_di
WHERE ds = 20230110
AND forecast_date = 20230111


SELECT *
FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
where ds > 20230109
;

SELECT * FROM alg_prd.ads_forecast_table_evaluation_di
where ds >= 20230106 AND ds < 20230113
AND model_name = 'final'
AND forecast_qty is null
;

SELECT ds,forecast_date,count(1)
FROM alg_prd.dws_forecast_table_result_di
where ds=20230110
AND source = 'lgbm'
group by ds,forecast_date



SELECT *
FROM alg_prd.dwd_forecast_table_model_di
where ds=20230105
AND source = 'lgbm'
group by ds,forecast_date

SELECT *
FROM alg_prd.ads_forecast_table_evaluation_di
where ds = 20230108;