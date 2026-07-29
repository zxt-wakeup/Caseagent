--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-22 15:53:36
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
-- SQL名称：周转天数波动监控（最近一天 vs 历史7天）
-- 功能：对比门店/品类/物料的最近一天周转天数与历史7天平均周转天数，
--       波动超过阈值（默认50%）则打标warning=1
-- 输出：三个维度的监控结果，包含编码和名称
-- ============================================================================
-- 0. 参数设置（阈值可配置，默认0.5表示50%）
--todo:store_code 全部改成shop_id
WITH params AS 
(
    SELECT  ${turnover_warning_threshold} AS threshold_pct -- 波动阈值，例如0.5
)
-- ============================================================================
-- 1. 获取中台门店列表
-- ============================================================================
-- 智能开货+中台
--如果没有的话，ads_algo_gyl_base_organization_day_df(store_code = store_code or store_code = store_old_code)——>pos_store_id
,mid_stores AS 
(
    SELECT  store_name
    FROM    argo_2.src_feishu_argo_mid_store_df
    WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
    AND     flag = '是'
)
,algo_store AS 
(
    SELECT  store_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY store_name
) --智能开货的门店
-- ============================================================================
-- 2. 基础数据：从中台门店获取库存和销售数据，排除损耗物料，只取推荐物料且销售>0
--    时间范围：历史7天 + 最近一天（共8天）
-- ============================================================================
,material_band AS (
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
,base_data AS 
(
    SELECT  ds
            ,store_code
            ,store_name
            ,shop_id
            ,material_code
            ,material_name
            ,parent_category_id
            ,parent_category_name
            ,inventory
            ,reduce_sale_out
    FROM    argo_2.dwd_algo_seal_stock_all_index_df a
    WHERE   ds >= '${today-8}' -- 历史7天起始（包含）
    AND     ds <= '${today-1}' -- 最近一天
    AND     reduce_sale_out <> 0
    AND     is_recommend = 1
    AND     store_name IN (
                SELECT  store_name
                FROM    mid_stores
            ) --中台
    AND     store_name IN (
                SELECT  store_name
                FROM    algo_store
            ) --智能开货
    AND     NOT 
EXISTS(
                SELECT  1
                FROM    argo_2.src_scm_material_configuration_item_df AS xlt
                WHERE   xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                AND     a.material_code = xlt.material_code
                AND     xlt.dr = 'N'
                AND     xlt.config_type = 'LABEL'
                AND     xlt.config_value = 'WASTAGE'
            ) --剔除消耗品
)
-- ============================================================================
-- 3. 维度1：门店维度（含shop_id和store_name）
-- ============================================================================
,store_recent AS 
(
    SELECT  shop_id
            ,max(store_name) as store_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds = '${today-1}'
    GROUP BY shop_id
)
,store_history AS 
(
    SELECT  shop_id
            ,max(store_name) as store_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds >= '${today-8}'
    AND     ds <= '${today-2}'
    GROUP BY shop_id
)
,store_turnover AS 
(
    SELECT  '${today-1}' AS stat_date
            ,'门店维度' AS dimension
            ,COALESCE(r.shop_id,h.shop_id) AS shop_id
            ,COALESCE(r.store_name,h.store_name) AS store_name
            ,CAST(NULL AS STRING) AS category_code
            ,CAST(NULL AS STRING) AS category_name
            ,CAST(NULL AS STRING) AS material_code
            ,CAST(NULL AS STRING) AS material_name
            ,r.total_inventory
            ,NULLIF(r.total_sales,0) as total_sales
               ,h.total_inventory AS history_inventory
            , NULLIF(h.total_sales,0) AS history_total_sales
            ,ROUND(r.total_inventory / NULLIF(r.total_sales,0),4) AS recent_turnover_days
            ,ROUND(h.total_inventory / NULLIF(h.total_sales,0),4) AS history_turnover_days
            
            ,ROUND(ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                        h.total_inventory / NULLIF(h.total_sales,0)
            )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0),4) AS change_rate
            ,(
                        SELECT  threshold_pct
                        FROM    params
                    )  AS threshold_pct
            ,CASE   WHEN ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                                h.total_inventory / NULLIF(h.total_sales,0)
                    )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0) >= (
                                SELECT  threshold_pct
                                FROM    params
                            )  THEN 1
                    ELSE 0
            END AS warning
            ,'${today}' AS etl_time
    FROM    store_recent r
    FULL OUTER JOIN store_history h
    ON      r.shop_id = h.shop_id
    AND     r.store_name = h.store_name
    WHERE   r.total_sales > 0
    AND     h.total_sales > 0
)
-- ============================================================================
-- 4. 维度2：门店+分类维度（含store_code, store_name, category_code, category_name）
-- ============================================================================
,store_cat_recent AS 
(
    SELECT  shop_id
            ,max(store_name) as store_name
            ,parent_category_id
            ,parent_category_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds = '${today-1}'
    GROUP BY shop_id
             ,parent_category_id
             ,parent_category_name
)
,store_cat_history AS 
(
    SELECT  shop_id
            ,max(store_name) as store_name
            ,parent_category_id
            ,parent_category_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds >= '${today-8}'
    AND     ds <= '${today-2}'
    GROUP BY shop_id
             ,parent_category_id
             ,parent_category_name
)
,store_cat_turnover AS 
(
    SELECT  '${today-1}' AS stat_date
            ,'门店+分类维度' AS dimension
            ,COALESCE(r.shop_id,h.shop_id) AS shop_id
            ,COALESCE(r.store_name,h.store_name) AS store_name
            ,COALESCE(r.parent_category_id,h.parent_category_id) AS category_code
            ,COALESCE(r.parent_category_name,h.parent_category_name) AS category_name
            ,CAST(NULL AS STRING) AS material_code
            ,CAST(NULL AS STRING) AS material_name
            ,r.total_inventory
            ,NULLIF(r.total_sales,0) AS total_sales
            ,h.total_inventory AS history_inventory
            , NULLIF(h.total_sales,0) AS history_total_sales
            ,ROUND(r.total_inventory / NULLIF(r.total_sales,0),4) AS recent_turnover_days
            ,ROUND(h.total_inventory / NULLIF(h.total_sales,0),4) AS history_turnover_days
            ,ROUND(ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                        h.total_inventory / NULLIF(h.total_sales,0)
            )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0),4) AS change_rate
            ,(
                        SELECT  threshold_pct
                        FROM    params
                    )  AS threshold_pct
            ,CASE   WHEN ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                                h.total_inventory / NULLIF(h.total_sales,0)
                    )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0) >= (
                                SELECT  threshold_pct
                                FROM    params
                            )  THEN 1
                    ELSE 0
            END AS warning
            ,'${today}' AS etl_time
    FROM    store_cat_recent r
    FULL OUTER JOIN store_cat_history h
    ON      r.shop_id = h.shop_id
    AND     r.store_name = h.store_name
    AND     r.parent_category_id = h.parent_category_id
    AND     r.parent_category_name = h.parent_category_name
    WHERE   r.total_sales > 0
    AND     h.total_sales > 0
)
-- ============================================================================
-- 5. 维度3：门店+分类+物料维度（含所有编码和名称）
-- ============================================================================
,material_recent AS 
(
    SELECT  shop_id
            ,store_name
            ,parent_category_id
            ,parent_category_name
            ,material_code
            ,MAX(material_name) AS material_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds = '${today-1}'
    GROUP BY shop_id
             ,store_name
             ,parent_category_id
             ,parent_category_name
             ,material_code
)
,material_history AS 
(
    SELECT  shop_id
            ,store_name
            ,parent_category_id
            ,parent_category_name
            ,material_code
            ,MAX(material_name) AS material_name
            ,SUM(inventory) AS total_inventory
            ,SUM(reduce_sale_out) AS total_sales
    FROM    base_data
    WHERE   ds >= '${today-8}'
    AND     ds <= '${today-2}'
    GROUP BY shop_id
             ,store_name
             ,parent_category_id
             ,parent_category_name
             ,material_code
)
,material_turnover AS 
(
    SELECT  '${today-1}' AS stat_date
            ,'门店+分类+物料维度' AS dimension
            ,COALESCE(r.shop_id,h.shop_id) AS shop_id
            ,COALESCE(r.store_name,h.store_name) AS store_name
            ,COALESCE(r.parent_category_id,h.parent_category_id) AS category_code
            ,COALESCE(r.parent_category_name,h.parent_category_name) AS category_name
            ,COALESCE(r.material_code,h.material_code) AS material_code
            ,COALESCE(r.material_name,h.material_name) AS material_name
            ,r.total_inventory AS total_inventory
            ,NULLIF(r.total_sales,0) AS total_sales
            ,h.total_inventory AS history_inventory
            , NULLIF(h.total_sales,0) AS history_total_sales
            ,ROUND(r.total_inventory / NULLIF(r.total_sales,0),4) AS recent_turnover_days
            ,ROUND(h.total_inventory / NULLIF(h.total_sales,0),4) AS history_turnover_days
            ,ROUND(ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                        h.total_inventory / NULLIF(h.total_sales,0)
            )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0),4) AS change_rate
            ,(
                        SELECT  threshold_pct
                        FROM    params
                    )  AS threshold_pct
            ,CASE   WHEN ABS((r.total_inventory / NULLIF(r.total_sales,0)) - (
                                h.total_inventory / NULLIF(h.total_sales,0)
                    )) / NULLIF(h.total_inventory / NULLIF(h.total_sales,0),0) >= (
                                SELECT  threshold_pct
                                FROM    params
                            )  THEN 1
                    ELSE 0
            END AS warning
            ,'${today}' AS etl_time
    FROM    material_recent r
    FULL OUTER JOIN material_history h
    ON      r.shop_id = h.shop_id
    AND     r.store_name = h.store_name
    AND     r.parent_category_id = h.parent_category_id
    AND     r.parent_category_name = h.parent_category_name
    AND     r.material_code = h.material_code
    WHERE   r.total_sales > 0
    AND     h.total_sales > 0
) -- ============================================================================
-- 6. 合并三个维度结果，写入目标表
-- ============================================================================
INSERT OVERWRITE TABLE argo_2_dev.ads_turnover_monitor_df PARTITION (ds = '${today-1}')
--门店维度
SELECT  stat_date
        ,dimension
        ,shop_id AS store_code
        ,store_name
        ,category_code
        ,category_name
        ,material_code
        ,material_name
        ,recent_turnover_days
        ,history_turnover_days
        ,change_rate
        ,threshold_pct
        ,warning
        ,etl_time
        ,cast(NULL AS STRING) as band
        ,total_inventory
        ,total_sales
        ,history_inventory
        ,history_total_sales
FROM    store_turnover
UNION ALL
--门店+分类
SELECT  stat_date
        ,dimension
        ,shop_id as store_code
        ,store_name
        ,category_code
        ,category_name
        ,material_code
        ,material_name
        ,recent_turnover_days
        ,history_turnover_days
        ,change_rate
        ,threshold_pct
        ,warning
        ,etl_time
        ,CAST(NULL AS  string) AS band
        ,total_inventory
        ,total_sales
         ,history_inventory
        ,history_total_sales
FROM    store_cat_turnover
UNION ALL
--门店+分类+物料
SELECT  stat_date
        ,dimension
        ,a.shop_id as store_code
        ,store_name
        ,category_code
        ,category_name
        ,a.material_code
        ,material_name
        ,recent_turnover_days
        ,history_turnover_days
        ,change_rate
        ,threshold_pct
        ,warning
        ,etl_time
        ,coalesce(material_band,'E') AS band
        ,total_inventory
        ,total_sales
         ,history_inventory
        ,history_total_sales
FROM    material_turnover a LEFT  JOIN material_band b 
ON a.shop_id = b.pos_store_id and a.material_code = b.material_code
;
-- ============================================================================
-- 目标表结构（需提前创建，已包含code和name字段）
-- ============================================================================
-- CREATE TABLE IF NOT EXISTS argo_2.ads_turnover_monitor_df (
--     stat_date           STRING COMMENT '统计日期（最近一天）',
--     dimension           STRING COMMENT '监控维度',
--     store_code          STRING COMMENT '门店编码',
--     store_name          STRING COMMENT '门店名称',
--     category_code       STRING COMMENT '品类编码',
--     category_name       STRING COMMENT '品类名称',
--     material_code       STRING COMMENT '物料编码',
--     material_name       STRING COMMENT '物料名称',
--     recent_turnover_days DECIMAL(10,4) COMMENT '最近一天周转天数',
--     history_turnover_days DECIMAL(10,4) COMMENT '历史7天周转天数',
--     change_rate         DECIMAL(10,4) COMMENT '波动率（绝对值）',
--     threshold_pct       DECIMAL(10,4) COMMENT '预警阈值',
--     warning             INT COMMENT '预警标记（1=波动超阈值）',
--     etl_time            STRING COMMENT '数据写入时间'
-- )
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_周转天数监控');