--odps sql 
--********************************************************************--
--创建时间:2022-11-22 18:38:45
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_dish_calssify_evaluation_di_test PARTITION (ds,model)
SELECT  
    od.store_code
    ,od.dish_type_children_code
    ,CASE 
        WHEN od.dish_type_children_code = '19999' THEN '锅底类' 
        WHEN od.dish_type_children_code = '1301' THEN '饮料' 
    ELSE b.dish_type_children_name END AS dish_type_children_name
    ,NULL 
    ,od.qty
    ,'' 
    ,''
    ,''
    ,od.adb_time
    ,TO_DATE(od.adb_time,'yyyymmdd') AS data_time
    ,GETDATE()
    ,UUID()
    ,od.adb_time as ds
    ,'lgbm'         AS model  
FROM    alg_prd.ods_forecast_dish_classify_reg_di_test od
LEFT JOIN(
    SELECT 
        store_code
        ,dish_type_children_code
        ,MAX(dish_type_children_name) AS dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N'
    GROUP BY store_code,dish_type_children_code
    ) b
ON od.store_code = b.store_code
AND od.dish_type_children_code = b.dish_type_children_code
WHERE od.ds = '${bizdate}'
and od.store_code IN (SELECT store_code 
            FROM cmdm.dim_pub_store_basic
            WHERE ds = '${bizdate}'
            AND store_status_code = 0
            AND store_type='大陆')


-- SELECT 
--     alg.store_code                --门店id
--     ,alg.dish_type_children_code  --菜品分类id
--     ,CASE 
--         WHEN alg.dish_type_children_code = '19999' THEN '锅底类' 
--         WHEN alg.dish_type_children_code = '1301' THEN '饮料' 
--     ELSE b.dish_type_children_name END AS dish_type_children_name  --'菜品分类展示名称',
--     ,CAST(alg.qty AS BIGINT)     AS pred_qty --预测销量
--     ,od.qty            AS real_qty --实际销量
--     ,alg.version         --版本号
--     ,'lgbm'  AS source     --'来源'
--     ,'lgbm'  AS model_name --'模型',
--     ,alg.adb_time            --业务日期
--     ,TO_DATE(alg.adb_time,'yyyymmdd') AS data_time      --'业务日期'
--     ,GETDATE()       AS etl_time   --数据写入时间
--     ,UUID()          AS data_id 
--     ,alg.adb_time    AS ds
--     ,'lgbm'         AS model    
-- FROM (
--     SELECT
--         store_code,
--         dish_type_children_code,
--         forecast_date AS adb_time,
--         forecast_qty AS qty,
--         version,
--         ds
--     FROM alg_prd.dwd_forecast_dish_calssify_model_di_test
--     WHERE ds >= '${start}' 
--     AND ds < '${bizdate}'
--     AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
--     AND source='lgbm'
--     UNION ALL
--     SELECT
--         store_code,
--         dish_type_children_code,
--         forecast_date AS adb_time,
--         forecast_qty AS qty,
--         version,
--         ds
--     FROM alg_prd.dwd_forecast_dish_calssify_model_di_test
--     WHERE ds = '${bizdate}'
--     AND source='lgbm'
--     ) AS alg
-- LEFT JOIN alg_prd.ods_forecast_dish_classify_reg_di_test od
-- ON alg.store_code = od.store_code
-- AND alg.dish_type_children_code = od.dish_type_children_code
-- AND alg.adb_time = od.ds
-- AND od.ds = '${bizdate}'--AND od.ds = '${bizdate}' 后期改成
-- LEFT JOIN(
--     SELECT 
--         store_code
--         ,dish_type_children_code
--         ,MAX(dish_type_children_name) AS dish_type_children_name
--     FROM cmdm.dim_itm_dish
--     WHERE ds = '${bizdate}'
--     AND is_delete = 'N'
--     GROUP BY store_code,dish_type_children_code
--     ) b
-- ON alg.store_code = b.store_code
-- AND alg.dish_type_children_code = b.dish_type_children_code
-- WHERE alg.store_code IN (SELECT store_code 
--                         FROM cmdm.dim_pub_store_basic
--                         WHERE ds = '${bizdate}'
--                         AND store_status_code = 0
--                         AND store_type='大陆')
-- -- and alg.adb_time = 20221121
-- ;

