--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2026-04-21 20:00:31
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- ********************************************************************--
-- author:张敏-宋振组
-- create time:2026-04-22 15:08:05
-- ********************************************************************--
-- ============================================================================
-- 菜品预测偏差监控（badcase 标记 ）
-- 输出表：argo_2.ads_forecast_dish_sale_monitor_df
-- ============================================================================
set odps.sql.type.system.odps2 = true;

-- 1. 有效门店：同时属于“智能开货”和“中台门店”
WITH valid_stores_detail AS (
    SELECT 
        t1.pos_store_id,
        t1.store_old_code,
        t1.store_code,
        t1.store_name
    FROM (
        SELECT DISTINCT pos_store_id, store_name,store_old_code,store_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) t1
    INNER JOIN (
        SELECT store_name
        FROM argo_2.src_feishu_argo_mid_store_df
        WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
          AND flag = '是'
    ) t2 ON t1.store_name = t2.store_name
    GROUP BY  t1.pos_store_id,
        t1.store_old_code,
        t1.store_code,
        t1.store_name
),
valid_stores as (
SELECT  pos_store_id
        ,store_code
        ,store_name
FROM    (
            SELECT  pos_store_id
                    ,store_code
                    ,store_name
            FROM    valid_stores_detail
            GROUP BY pos_store_id
                        ,store_code
                        ,store_name

            UNION ALL

            SELECT  pos_store_id
                    ,store_old_code AS store_code
                    ,store_name
            FROM    valid_stores_detail
            WHERE   store_old_code IS NOT NULL
            GROUP BY pos_store_id
                        ,store_old_code
                        ,store_name
        ) tt
GROUP BY pos_store_id
            ,store_code
            ,store_name
            )
,
-- 2. 菜品预测偏差明细数据（带badcase标记）
forecast_detail AS (
    SELECT  
    pos_store_id
    ,store_name
    ,dish_unicode AS dish_code
    ,dish_name
    ,forecast_qty
    ,real_qty
    ,ABS(forecast_qty - real_qty) AS abs_deviation
    ,ROUND(ABS(forecast_qty - real_qty) / NULLIF(real_qty,0),4) AS deviation_rate -- 正向badcase：预测偏高 且 绝对偏差>5 且 偏差率>0.2
    ,CASE   WHEN forecast_qty > real_qty
                AND (forecast_qty - real_qty) > 5
                AND (forecast_qty - real_qty) / NULLIF(real_qty,0) > 0.2 THEN 1
            ELSE 0
    END AS positive_badcase -- 负向badcase：预测偏低 且 绝对偏差>5 且 偏差率>0.2
    ,CASE   WHEN real_qty > forecast_qty
                AND (real_qty - forecast_qty) > 5
                AND (real_qty - forecast_qty) / NULLIF(forecast_qty,0) > 0.2 THEN 1
            ELSE 0
    END AS negative_badcase -- 综合badcase：正向或负向任一为1
    ,CASE   WHEN (forecast_qty > real_qty
                AND (forecast_qty - real_qty) > 5
                AND (forecast_qty - real_qty) / NULLIF(real_qty,0) > 0.2)
                OR (
                        real_qty > forecast_qty
                            AND (
                                    real_qty - forecast_qty
                        ) > 5
                            AND (
                                    real_qty - forecast_qty
                        ) / NULLIF(forecast_qty,0) > 0.2
            ) THEN 1
            ELSE 0
    END AS combined_badcase
    FROM 
    (SELECT 
    v.pos_store_id,
    v.store_name,
    f.dish_code
    ,f.dish_unicode,
    f.dish_name,
    sum(f.forecast_qty) AS forecast_qty,
    SUM(f.real_qty) AS real_qty
    FROM    (
                SELECT  store_code
                        ,dish_code
                        ,dish_name
                        ,dish_unicode
                        ,SUM(forecast_qty) AS forecast_qty
                        ,SUM(real_qty) AS real_qty
                FROM    alg_prd.ads_forecast_dish_sale_evaluation_di
                WHERE   ds = '${bizdate}'
                AND     model = 'final'
                AND     real_qty > 0
                GROUP BY store_code
                        ,dish_code
                        ,dish_name
                        ,dish_unicode
            ) f
    INNER JOIN valid_stores v
    ON      f.store_code = v.store_code 
    GROUP BY v.pos_store_id,
    v.store_name,
    f.dish_code
    ,f.dish_unicode,
    f.dish_name)tt
)
,
band AS 
(
    SELECT  dish_unicode
            ,abc_band AS band
    FROM    argo_2.ads_argo_dish_profit_abcde_di
    WHERE   ds = MAX_PT('argo_2.ads_argo_dish_profit_abcde_di')
    GROUP BY dish_unicode
             ,abc_band
) 
-- 4. 输出：明细行 + 整体行
INSERT OVERWRITE TABLE argo_2.ads_forecast_dish_sale_monitor_df PARTITION(ds='${bizdate}')
SELECT
    a.pos_store_id as store_code,
    store_name,
    a.dish_code,
    dish_name,
    forecast_qty,
    real_qty,
    abs_deviation,
    deviation_rate,
    positive_badcase,
    negative_badcase,
    combined_badcase AS warning,
    '${bizdate}' AS etl_time,
    coalesce(b.band,'E') AS band
FROM forecast_detail  a 
LEFT JOIN band b
ON      a.dish_code = b.dish_unicode


-- ============================================================================
-- 目标表建表语句（需提前执行一次）
-- ============================================================================
-- DROP TABLE argo_2.ads_forecast_dish_sale_monitor_df;
-- ============================================================================
-- 目标表建表语句
-- 表名：argo_2.ads_forecast_dish_sale_monitor_df
-- 用途：存储菜品预测偏差监控结果（含badcase标记）
-- -- ============================================================================
-- CREATE TABLE IF NOT EXISTS argo_2.ads_forecast_dish_sale_monitor_df (
--     store_code          STRING      COMMENT '门店编码',
--     store_name          STRING      COMMENT '门店名称',
--     dish_code           STRING      COMMENT '菜品编码',
--     dish_name           STRING      COMMENT '菜品名称',
--     forecast_qty        DOUBLE      COMMENT '预测销量',
--     real_qty            DOUBLE      COMMENT '实际销量',
--     abs_deviation       DOUBLE      COMMENT '绝对偏差',
--     deviation_rate      DOUBLE      COMMENT '偏差率',
--     positive_badcase    INT         COMMENT '正向badcase（预测偏高且超阈值）',
--     negative_badcase    INT         COMMENT '负向badcase（预测偏低且超阈值）',
--     warning             INT         COMMENT '综合badcase（正向或负向）',
--     etl_time            STRING      COMMENT 'ETL时间（格式yyyymmdd）'
-- )
-- PARTITIONED BY 
-- (
--     ds                 STRING
-- )
-- STORED AS aliorc
-- TBLPROPERTIES ('columnar.nested.type' = 'true','comment' = '指标计算中台门店表_菜品预测监控')
-- ;