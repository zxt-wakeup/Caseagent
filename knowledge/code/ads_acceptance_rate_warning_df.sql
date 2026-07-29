--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-22 16:09:01
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- ============================================================================
-- 采纳率监控（中台+智能开货门店，门店+物料维度）
-- 功能：本周采纳率 vs 上周采纳率，提升超过阈值则预警
-- 输出表：argo_2.ads_acceptance_rate_warning_df
-- ============================================================================
set odps.sql.type.system.odps2 = true;

-- 0. 参数配置（阈值可调，默认0.5表示50%）
WITH params AS (
    SELECT ${acceptance_warning_threshold} AS threshold_pct
),

-- 1. 有效门店：同时属于“智能开货”和“中台门店”
valid_stores AS (
    SELECT 
        t1.pos_store_id,
        t1.store_name
    FROM (
        SELECT DISTINCT store_code, store_old_code,store_name,pos_store_id
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) t1 --门店主数据表 智能开货
    INNER JOIN (
        SELECT store_name
        FROM argo_2.src_feishu_argo_mid_store_df
        WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
          AND flag = '是'
    ) t2 ON t1.store_name = t2.store_name --中台门店
    GROUP BY t1.pos_store_id,t1.store_name
),

-- 2. 基础数据（本周+上周，只保留有效门店）
mid_tb AS (
SELECT 
a.adb_time,
b.pos_store_id AS store_code,
a.store_name,
a.material_code,
a.material_name,
a.store_operation_adoption,
a.recommendation_qty
FROM 
    (SELECT  
        adb_time,
        sales_warning.store_code,
        store_name,
        sales_warning.material_code,
        material_name,
        algo_yy AS store_operation_adoption,--运营采纳行数
        zs AS recommendation_qty --推荐行数
    FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS sales_warning
    WHERE ds >= '${today-16}'          -- 覆盖上周和本周的范围
      AND ds <= '${today-3}'
      AND adb_time >= '${today-16}'
      AND adb_time <= '${today-3}'
      AND store_name IN (SELECT store_name FROM valid_stores)   -- 双重卡控
)a LEFT JOIN (select store_name,pos_store_id FROM valid_stores) b ON a.store_name = b.store_name
),

-- 3. 本周数据（today-8 ~ today-2）
current_week AS (
    SELECT  
        '${bizdate}' AS stat_date,
        store_code,
        store_name,
        material_code,
        material_name,
        SUM(store_operation_adoption) AS total_store_operation_adoption,
        SUM(recommendation_qty) AS total_recommendation_qty,
        SUM(store_operation_adoption) / NULLIF(SUM(recommendation_qty), 0) AS current_acceptance_rate
    FROM mid_tb
    WHERE adb_time >= '${today-9}'
      AND adb_time <= '${today-3}'
      AND recommendation_qty > 0
    GROUP BY store_name, material_code, material_name,store_code
),

-- 4. 上周数据（today-15 ~ today-9）
last_week AS (
    SELECT  
        store_code,
        material_code,
        SUM(store_operation_adoption) AS last_store_operation_adoption,
        SUM(recommendation_qty) AS last_recommendation_qty,
        SUM(store_operation_adoption) / NULLIF(SUM(recommendation_qty), 0) AS last_acceptance_rate
    FROM mid_tb
    WHERE adb_time >= '${today-16}'
      AND adb_time <= '${today-10}'
      AND recommendation_qty > 0
    GROUP BY store_code, material_code
)
,
--菜品对应到物料维度的band 
material_band AS (
SELECT
    pos_store_id,
    material_code,
    MIN(abc_band) AS material_band
FROM (
    SELECT DISTINCT
        m.pos_store_id,
        m.material_code,
        d.abc_band
    FROM argo_2.dwd_dish_status_df m
     JOIN argo_2.ads_argo_dish_profit_abcde_di d
        ON m.dish_unicode = d.dish_unicode
        AND d.ds = MAX_PT('argo_2.ads_argo_dish_profit_abcde_di')   -- 取菜品表最大分区
    WHERE m.ds = MAX_PT('argo_2.dwd_dish_status_df')                -- 取物料关系表最大分区
      AND m.is_sale = 'Y'
      AND m.is_delete = 'N'
) t
GROUP BY pos_store_id, material_code
)
-- 5. 最终输出：写入目标表
-- 最好用pos_store_id  一个门店可以对应多个store_code 主营门店变成加盟店，store_code会变
INSERT OVERWRITE TABLE argo_2.ads_acceptance_rate_warning_df PARTITION(ds='${bizdate}')
SELECT  
    c.stat_date,
    c.store_code,
    c.store_name,
    c.material_code,
    c.material_name,
    c.total_recommendation_qty,
    c.total_store_operation_adoption,
    ROUND(c.current_acceptance_rate, 4) AS current_acceptance_rate,
    ROUND(COALESCE(l.last_acceptance_rate, 0), 4) AS last_acceptance_rate,
    ROUND(COALESCE(c.current_acceptance_rate - l.last_acceptance_rate, 0), 4) AS acceptance_rate_change,
    CASE 
        WHEN COALESCE(c.current_acceptance_rate - l.last_acceptance_rate, 0) < -1 * (SELECT threshold_pct FROM params) 
        THEN 1 
        ELSE 0 
    END AS warning,
    (SELECT threshold_pct FROM params) AS threshold_pct,
    '${today}' AS etl_time   -- 修改为字符串日期
    ,coalesce(material_band,'E') AS band
FROM current_week c
LEFT JOIN last_week l
    ON c.store_code = l.store_code
    AND c.material_code = l.material_code
LEFT JOIN material_band band
ON c.material_code = band.material_code
AND c.store_code = band.pos_store_id

-- ============================================================================
-- 目标表建表语句（需提前执行，etl_time 类型已改为 STRING）
-- ============================================================================
-- DROP TABLE argo_2.ads_acceptance_rate_warning_df
-- CREATE TABLE IF NOT EXISTS argo_2.ads_acceptance_rate_warning_df (
--     stat_date                       STRING COMMENT '统计日期（今天）',
--     store_code                      STRING COMMENT '门店编码',
--     store_name                      STRING COMMENT '门店名称',
--     material_code                   STRING COMMENT '物料编码',
--     material_name                   STRING COMMENT '物料名称',
--     total_recommendation_qty        DOUBLE COMMENT '推荐总量',               -- 改为 DOUBLE
--     total_store_operation_adoption  DOUBLE COMMENT '门店采纳运营总量',       -- 改为 DOUBLE
--     current_acceptance_rate         DECIMAL(10,4) COMMENT '本周采纳率',
--     last_acceptance_rate            DECIMAL(10,4) COMMENT '上周采纳率',
--     acceptance_rate_change          DECIMAL(10,4) COMMENT '采纳率变化（本周-上周）',
--     warning                         INT COMMENT '预警标记（1=提升超过阈值）',
--     threshold_pct                   DECIMAL(10,4) COMMENT '预警阈值',
--     etl_time                        STRING COMMENT 'ETL时间（格式yyyymmdd）'
-- )
-- PARTITIONED BY (ds STRING COMMENT '分区日期，格式yyyymmdd')
-- STORED AS ALIORC
-- TBLPROPERTIES ('columnar.nested.type' = 'true','comment' = '指标计算中台门店表_策略采纳率监控')
-- ;

-- ALTER TABLE argo_2.ads_forecast_table_monitor_df 
-- ADD COLUMNS (
--     band STRING COMMENT '利润band'
-- );