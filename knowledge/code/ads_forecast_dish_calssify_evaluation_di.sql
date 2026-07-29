--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.dws_forecast_dish_calssify_result_di
--@exclude_output=alg_prd.ads_forecast_dish_calssify_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2022-08-17 10:06:07
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：（菜品分类销量预测评价数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_calssify_evaluation_di PARTITION (ds,model)
SELECT a.store_code                  --'门店ID',
      ,a.dish_type_children_code     --'菜品小类编码',
      ,CASE 
        WHEN a.dish_type_children_code = '19999' THEN '锅底类' 
        WHEN a.dish_type_children_code = '1301' THEN '饮料' 
        ELSE b.dish_type_children_name END AS dish_type_children_name     --'菜品分类展示名称',
      ,CASE WHEN CAST(a.pred_qty AS BIGINT ) < 0 THEN 0 ELSE CAST(a.pred_qty AS BIGINT ) END     AS pred_qty       --'预测销量',
      ,c.sale_quantity AS real_qty   --'实际销量',
      ,a.version                     --'版本号',
      ,a.source                      --'来源'
      ,'hw'         AS model_name --'模型',
      ,a.pred_date     AS adb_time   --业务日期
      ,TO_DATE(a.pred_date,'yyyymmdd') AS data_time      --'业务日期'
      ,GETDATE()       AS etl_time   --数据写入时间
      ,UUID()          AS data_id 
      ,a.pred_date
      ,'hw'         AS model    
FROM (SELECT store_code               --门店ID
            ,dish_type_children_code  --菜品小类编码
            ,ROUND(forecast_qty,0) AS pred_qty                 --预测销量
            ,version                  --版本号
            ,source                   --来源
            ,forecast_date AS pred_date --业务日期
        FROM alg_prd.dwd_forecast_dish_calssify_model_di a
       WHERE ds = '${bizdate}'
         AND source = 'hw'
      UNION ALL
      SELECT store_code               --门店ID
            ,dish_type_children_code  --菜品小类编码
            ,ROUND(forecast_qty,0) AS pred_qty --预测销量
            ,version                  --版本号
            ,source                   --来源
            ,forecast_date AS pred_date                --业务日期
        FROM alg_prd.dwd_forecast_dish_calssify_model_di a
       WHERE forecast_date = '${bizdate}'
         AND source = 'hw'
         AND ds = '${bizdate_2}') a
 LEFT JOIN(SELECT store_code
                 ,dish_type_children_code
                 ,MAX(dish_type_children_name) AS dish_type_children_name
             FROM cmdm.dim_itm_dish
             WHERE ds = '${bizdate}'
               AND is_delete = 'N'
             GROUP BY store_code
                      ,dish_type_children_code
            ) b
        ON a.store_code = b.store_code
       AND a.dish_type_children_code = b.dish_type_children_code
 LEFT JOIN(SELECT store_code
                 ,dish_type_children_code
                 ,sale_quantity
                 ,ds
             FROM alg_prd.ods_forecast_dish_classify_basedata_di
             WHERE ds = '${bizdate}'
            ) c
        ON a.store_code = c.store_code
       AND a.dish_type_children_code = c.dish_type_children_code
       AND a.pred_date = c.ds
WHERE a.store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        --AND store_type='大陆'
                        AND country_name LIKE '%中国%')
;
 