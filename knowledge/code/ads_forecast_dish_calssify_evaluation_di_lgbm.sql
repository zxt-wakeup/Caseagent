--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.dwd_forecast_dish_calssify_model_di
--@exclude_output=alg_prd.ads_forecast_dish_calssify_evaluation_di
--@exclude_input=alg_prd.dwd_forecast_dish_classify_model_di
--@exclude_input=alg_prd.dwd_forecast_dish_calss_model_di
--odps sql 
--********************************************************************--
--创建时间:2022-08-29 14:11:37
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（菜品分类销量预测评价数据_LGBM）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
  

INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_calssify_evaluation_di PARTITION (ds,model)
SELECT 
    alg.store_code                --门店id
    ,alg.dish_type_children_code  --菜品分类id
    ,CASE 
        WHEN alg.dish_type_children_code = '19999' THEN '锅底类' 
        WHEN alg.dish_type_children_code = '1301' THEN '饮料' 
    ELSE b.dish_type_children_name END AS dish_type_children_name  --'菜品分类展示名称',
    ,CAST(alg.qty AS BIGINT)     AS pred_qty --预测销量
    ,od.sale_quantity            AS real_qty --实际销量
    ,alg.version         --版本号
    ,source  AS source     --'来源'
    ,source  AS model_name --'模型',
    ,alg.adb_time            --业务日期
    ,TO_DATE(alg.adb_time,'yyyymmdd') AS data_time      --'业务日期'
    ,GETDATE()       AS etl_time   --数据写入时间
    ,UUID()          AS data_id 
    ,alg.adb_time    AS ds
    ,source    
FROM (SELECT
    store_code,
    dish_type_children_code,
    forecast_date AS adb_time,
    forecast_qty AS qty,
    version,
    ds,
    source
    FROM alg_prd.dwd_forecast_dish_calssify_model_di
    --WHERE ds >= '${start}' AND     ds < '${bizdate}'
    WHERE ds = '${yestdate}'
    --AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    AND source IN ('lgbm')
    UNION ALL
    SELECT
    store_code,
    dish_type_children_code,
    forecast_date AS adb_time,
    forecast_qty AS qty,
    version,
    ds,
    source
    FROM alg_prd.dwd_forecast_dish_calssify_model_di
    WHERE ds = '${bizdate}'
    AND source IN ('lgbm')
    ) AS alg
 LEFT JOIN alg_prd.ods_forecast_dish_classify_basedata_di od
        ON alg.store_code = od.store_code
        AND alg.dish_type_children_code = od.dish_type_children_code
        AND alg.adb_time = od.ds
        AND od.ds = '${bizdate}'--AND od.ds = '${bizdate}' 后期改成
 LEFT JOIN(SELECT store_code
                 ,dish_type_children_code
                 ,MAX(dish_type_children_name) AS dish_type_children_name
             FROM cmdm.dim_itm_dish
             WHERE ds = '${bizdate}'
               AND is_delete = 'N'
             GROUP BY store_code
                      ,dish_type_children_code
            ) b
        ON alg.store_code = b.store_code
       AND alg.dish_type_children_code = b.dish_type_children_code
WHERE alg.store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        AND country_name LIKE '%中国%'
                        --AND store_type='大陆'
                        )
--  AND alg.store_code IN (SELECT store_code
--                        FROM edw_prd.dwd_trd_pos_bill_di 
--                        WHERE ds='${bizdate}'
--                        and pay_status=2  
--                        AND NVL(busi_table_cou,0) > 5)
 ;
    

