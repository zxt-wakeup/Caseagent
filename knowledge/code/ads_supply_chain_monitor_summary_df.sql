--odps sql 
--********************************************************************--
--创建时间:2026-05-06 11:08:28
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH today_date AS (
    SELECT
        DATE_ADD(TO_DATE('${today-31}', 'yyyyMMdd'), 30) AS today_date,
        REPLACE(CAST(DATE_ADD(TO_DATE('${today-31}', 'yyyyMMdd'), 30) AS STRING), '-', '') AS today_str,
        REPLACE(CAST(DATE_SUB(DATE_ADD(TO_DATE('${today-31}', 'yyyyMMdd'), 30), 6) AS STRING), '-', '') AS day_7_start,
        REPLACE(CAST(DATE_SUB(DATE_ADD(TO_DATE('${today-31}', 'yyyyMMdd'), 30), 2) AS STRING), '-', '') AS day_3_start
)
,detail AS 
(
    -- ===========================
    -- 门店维度指标
    -- ===========================
    -- 1. 桌数预测
    SELECT  calc_date AS dt
            ,'桌数预测' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING) AS dish_code
            ,CAST(NULL AS STRING) AS dish_name
            ,CAST(NULL AS STRING) AS material_code
            ,CAST(NULL AS STRING) AS material_name
            ,CAST(NULL AS STRING) AS category_code
            ,CAST(NULL AS STRING) AS category_name
            ,warning
            ,'门店' AS dimension
    FROM    argo_2.ads_forecast_table_monitor_df
    WHERE   ds >= '${today-32}'
    UNION ALL -- 2. 沽清率 - 门店维度
    SELECT  start_date AS dt
            ,'沽清率' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店' AS dimension
    FROM    argo_2.ads_gq_rate_monitor_df
    WHERE   ds >= '${today-31}'
    AND     dimension = '门店维度'
    UNION ALL -- 3. 周转 - 门店维度
    SELECT  stat_date AS dt
            ,'周转' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店' AS dimension
    FROM    argo_2.ads_turnover_monitor_df
    WHERE   ds >= '${today-31}'
    AND     dimension = '门店维度'
    UNION ALL -- ===========================
    -- 门店+菜品维度指标
    -- ===========================
    -- 4. 菜品预测
    SELECT  etl_time AS dt
            ,'菜品预测' AS index_name
            ,store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店+菜品' AS dimension
    FROM    argo_2.ads_forecast_dish_sale_monitor_df
    WHERE   ds >= '${today-31}'
    AND     band IN ('A','B','C','D')
    UNION ALL -- 5. 沽清率 - 门店+菜品维度
    SELECT  start_date AS dt
            ,'沽清率' AS index_name
            ,store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店+菜品' AS dimension
    FROM    argo_2.ads_gq_rate_monitor_df
    WHERE   ds >= '${today-31}'
    AND     dimension = '门店+菜品维度'
    AND     band IN ('A','B','C','D')
    UNION ALL -- ===========================
    -- 门店+物料维度指标
    -- ===========================
    -- 6. 采纳率
    SELECT  stat_date AS dt
            ,'采纳率' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,material_code
            ,material_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店+物料' AS dimension
    FROM    argo_2.ads_acceptance_rate_warning_df
    WHERE   ds >= '${today-31}'
    AND     band IN ('A','B','C','D')
    UNION ALL -- 7. 库存可信度
    SELECT  busi_date AS dt
            ,'库存可信度' AS index_name
            ,shop_id AS store_code
            ,shop_name AS store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,material_code
            ,material_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店+物料' AS dimension
    FROM    argo_2.ads_material_configuration_monitor_df
    WHERE   ds = '${bizdate}'
    AND     busi_date >= '${today-31}'
    AND     band IN ('A','B','C','D')
    UNION ALL -- 8. 短保品端到端预测
    SELECT  calc_date AS dt
            ,'短保品端到端预测' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,material_code
            ,material_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,warning
            ,'门店+物料' AS dimension
    FROM    argo_2.ads_short_shelf_badcase_monitor_df
    WHERE   ds >= '${today-31}'
    AND     band IN ('A','B','C','D')
    UNION ALL -- 9. 周转 - 门店+分类+物料维度
    SELECT  stat_date AS dt
            ,'周转' AS index_name
            ,store_code
            ,store_name
            ,CAST(NULL AS STRING)
            ,CAST(NULL AS STRING)
            ,material_code
            ,material_name
            ,category_code
            ,category_name -- 修正原处缺少的逗号
            ,warning
            ,'门店+物料' AS dimension
    FROM    argo_2.ads_turnover_monitor_df
    WHERE   ds >= '${today-31}'
    AND     dimension = '门店+分类+物料维度'
    AND     band IN ('A','B','C','D')
) -- 最终输出
INSERT OVERWRITE TABLE argo_2.ads_supply_chain_monitor_summary_df PARTITION (ds = '${bizdate}')
SELECT  /*+ MAPJOIN(t) */
        dt
        ,index_name
        ,store_code
        ,store_name
        ,dish_code
        ,dish_name
        ,material_code
        ,material_name
        ,category_code
        ,category_name
        ,1 AS is_last_30_days
        ,CASE   WHEN dt >= t.day_7_start THEN 1
                ELSE 0
        END AS is_last_7_days
        ,CASE   WHEN dt >= t.day_3_start THEN 1
                ELSE 0
        END AS is_last_3_days
        ,warning
        ,dimension
FROM    detail
CROSS JOIN today_date t
WHERE   dt IS NOT NULL
ORDER BY dt DESC,index_name
;
-- CREATE TABLE IF NOT EXISTS argo_2.ads_supply_chain_monitor_summary_df (
--     dt                 STRING  COMMENT '监控日期，格式yyyyMMdd',
--     index_name         STRING  COMMENT '指标名称：桌数预测/沽清率/周转/菜品预测/采纳率/库存可信度/短保品端到端预测',
--     store_code         STRING  COMMENT '门店编码',
--     store_name         STRING  COMMENT '门店名称',
--     dish_code          STRING  COMMENT '菜品编码（物料/菜品维度时有值）',
--     dish_name          STRING  COMMENT '菜品名称',
--     material_code      STRING  COMMENT '物料编码（物料维度时有值）',
--     material_name      STRING  COMMENT '物料名称',
--     category_code      STRING  COMMENT '分类编码（周转-物料维度时有值）',
--     category_name      STRING  COMMENT '分类名称',
--     is_last_30_days    INT     COMMENT '是否近30天，逻辑固定为1',
--     is_last_7_days     INT     COMMENT '是否近7天，1:是 0:否',
--     is_last_3_days     INT     COMMENT '是否近3天，1:是 0:否',
--     warning            INT     COMMENT '预警标记，1:预警 0:正常'
-- )
-- COMMENT '监控指标明细表，每日全量近30天数据覆盖'
-- PARTITIONED BY (ds STRING COMMENT '分区日期，yyyyMMdd')
-- LIFECYCLE 7;   -- 按需调整分区生命周期
