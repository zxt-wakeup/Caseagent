--odps sql 
--********************************************************************--
--创建时间:2026-04-30 10:17:23
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;
-- 门店维度历史30天数据，包含近30天异常天数、近7天异常天数 近3天异常天数
-- 桌数预测 
-- 沽清率
-- 周转 
SELECT  dt
        ,store_code
        ,store_name
        ,CAST(NULL AS STRING) AS dish_code
        ,CAST(NULL AS STRING) AS dish_name
        ,CAST(NULL AS STRING) AS material_code
        ,CAST(NULL AS STRING) AS material_name
        ,SUM(warning) AS bad_rows
        ,SUM(1) AS rows
FROM    (
            SELECT  calc_date AS dt
                    ,store_code
                    ,store_name
                    ,warning
            FROM    argo_2.ads_forecast_table_monitor_df
            WHERE   ds = '{bizdate_1}'
            UNION ALL
            SELECT  start_date AS dt
                    ,store_code
                    ,store_name
                    ,warning
            FROM    argo_2.ads_gq_rate_monitor_df
            WHERE   ds = '{bizdate}'
            AND     dimension = '门店维度'
            UNION ALL
            SELECT  stat_date AS dt
                    ,store_code
                    ,store_name
                    ,warning 
            FROM    argo_2.ads_turnover_monitor_df
            WHERE   ds = '{bizdate}'
            AND     dimension = '门店维度'
        ) tt
WHERE   dt IS NOT NULL
GROUP BY dt
            ,store_code
            ,store_name
   
--门店+菜品
--菜品预测
--沽清率
UNION ALL
SELECT  '门店+菜品' AS dimension
        ,*
FROM    (
            SELECT  dt
                    ,store_code
                    ,store_name
                    ,CAST(NULL AS STRING) AS dish_code
                    ,CAST(NULL AS STRING) AS dish_name
                    ,CAST(NULL AS STRING) AS material_code
                    ,CAST(NULL AS STRING) AS material_name
                    ,SUM(warning) AS bad_rows
                    ,SUM(1) AS rows
            FROM    (
                        SELECT  etl_time AS dt
                                ,store_code
                                ,store_name
                                ,dish_code
                                ,dish_name
                                ,warning
                        FROM    argo_2.ads_forecast_dish_sale_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  start_date AS dt
                                ,store_code
                                ,store_name
                                ,dish_code
                                ,dish_name
                                ,warning
                        FROM    argo_2.ads_gq_rate_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店+菜品维度'
                        AND     band IN ('A','B','C','D')
                    ) tt
            GROUP BY dt
                     ,store_code
                     ,store_name
                     ,dish_code
                     ,dish_name
        ) tt1
ORDER BY bad_rows DESC

--门店+物料
--采纳率
--盘点
--短保品端到端预测
--周转
SELECT  '门店+物料' AS dimension
        ,*
FROM    (
            SELECT  dt
                    ,store_code
                    ,store_name
                    ,CAST(NULL AS STRING) AS dish_code
                    ,CAST(NULL AS STRING) AS dish_name
                    ,material_code
                    ,material_name
                    ,SUM(warning) AS bad_rows
                    ,SUM(1) AS rows
            FROM    (
                        SELECT  stat_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                        FROM    argo_2.ads_acceptance_rate_warning_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  busi_date AS dt
                                ,shop_id AS store_code
                                ,shop_name AS store_name
                                ,material_code
                                ,material_name
                                ,warning
                        FROM    argo_2.ads_material_configuration_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  calc_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                        FROM    argo_2.ads_short_shelf_badcase_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  stat_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                        FROM    argo_2.ads_turnover_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店+分类+物料维度'
                        AND     band IN ('A','B','C','D')
                    ) t1
            GROUP BY dt
                     ,store_code
                     ,store_name
                     ,material_code
                     ,material_name
        ) t2
ORDER BY bad_rows DESC
LIMIT   10
