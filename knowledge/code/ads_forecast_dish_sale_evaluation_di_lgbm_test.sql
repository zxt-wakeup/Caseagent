--odps sql 
--********************************************************************--
--创建时间:2022-09-27 10:01:45
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_evaluation_di PARTITION (ds,model)
SELECT 
    UUID(),
    pred.store_code,
    pred.forecast_date AS adb_time,
    TO_DATE(pred.forecast_date,'yyyymmdd') AS data_time,
    pred.dish_unicode,
    item2.dish_code,
    item2.dish_name,
    item.dish_type_children_code,
    item.dish_type_children_name,
    pred.forecast_qty,
    real.sale_quantity AS real_qty,
    pred.version,
    pred.source,
    'lgbm' AS model_name,
    GETDATE() AS etl_time,
    pred.forecast_date AS ds,
    'lgbm_v2' AS model 
FROM (
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
    FROM alg_prd.dwd_forecast_dish_sale_model_di 
    WHERE ds >= '${start}' AND ds < '${bizdate}'
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
    AND source = 'lgbm_v2'
    UNION ALL 
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
    FROM alg_prd.dwd_forecast_dish_sale_model_di 
    WHERE ds = '${bizdate}'
    AND source = 'lgbm_v2'
    ) pred 
LEFT JOIN  alg_prd.ods_forecast_dish_sale_ratio_basedata_di_test real 
ON pred.forecast_date = real.ds 
AND pred.store_code = real.store_code 
AND pred.dish_unicode = real.dish_unicode 
AND real.ds = '${bizdate}'
LEFT JOIN(
    SELECT 
        distinct
        store_code,
        dish_unicode,
        case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
            else dish_type_children_code 
        end as dish_type_children_code,
        case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
            when dish_type_children_name = '饮料' then '饮料' 
            else dish_type_children_name 
        end as dish_type_children_name
    FROM alg_prd.dwd_forecast_itm_dish_df
    WHERE ds = MAX_PT('alg_prd.dwd_forecast_itm_dish_df')
    ) item 
ON pred.store_code = item.store_code
AND pred.dish_unicode = item.dish_unicode
LEFT JOIN (
    SELECT 
        DISTINCT 
        store_code
        ,dish_unicode
        ,dish_code
        ,dish_name 
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    )item2
ON pred.store_code = item2.store_code
AND pred.dish_unicode = item2.dish_unicode
WHERE pred.store_code IN (
    SELECT store_code 
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' 
    AND store_status_code = 0
    AND (store_type='大陆' OR city_name IN ('澳门','台湾','香港')) )
;

