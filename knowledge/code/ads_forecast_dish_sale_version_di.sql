--odps sql 
--********************************************************************--
--创建时间:2023-02-08 10:21:27
--创建者:孙文润 
--所属主题：算法域
--功能说明：菜品销量模型预测版本展示表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_version_di PARTITION (ds,model)
SELECT 
    UUID() AS data_id,
    pred.store_code,
    pred.forecast_date AS adb_time,
    TO_DATE(pred.forecast_date,'yyyymmdd') AS data_time,
    pred.dish_unicode,
    item.dish_code,
    item.dish_name,
    CASE WHEN SUBSTR(pred.dish_unicode,1,3) = 'pg_' THEN 'pg'
         WHEN item.dish_type_children_code IS NULL THEN '9990001111'
         ELSE item.dish_type_children_code
    END AS dish_type_children_code,
    CASE WHEN SUBSTR(pred.dish_unicode,1,3) = 'pg_' THEN '套餐内菜品'
         WHEN item.dish_type_children_code IS NULL THEN '其他'
         ELSE item.dish_type_children_name
    END AS dish_type_children_name,
    IF(pred.forecast_qty = 0,0.01,pred.forecast_qty) AS forecast_qty,
    pred.version,
    pred.source,
    'final' AS model_name,
    GETDATE() AS etl_time,
    pred.calc_log,
    pred.ds AS calc_date,
    pred.ds AS ds,
    'final' AS model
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
    FROM alg_prd.dws_forecast_dish_sale_result_di 
    WHERE ds = '${bizdate}'
    ) pred --预测
JOIN(
    SELECT 
        DISTINCT 
        store_code
        ,dish_code
        ,dish_name
        ,NVL(dish_unicode,dish_code) AS dish_unicode --无菜品唯一编码时用菜品编码代替
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
            else dish_type_children_code 
        end as dish_type_children_code
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
            when dish_type_children_name = '饮料' then '饮料' 
            else dish_type_children_name 
        end as dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    ) item 
ON pred.store_code = item.store_code
AND REPLACE(pred.dish_unicode,'pg_','') = item.dish_unicode
WHERE pred.store_code IN (
    SELECT store_code 
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' 
    --AND store_status_code = 0
    AND (store_type='大陆' OR city_name IN ('澳门','台湾','香港')) )
--AND pred.store_code = '120441'
;

