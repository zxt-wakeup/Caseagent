--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-22 15:52:10
--创建者:张敏-宋振组 
--所属主题：供应链域
--功能说明：中台门店沽清率监控（门店维度 & 门店+菜品维度），支持环比预警，输出菜品等级
--加工逻辑：基于近7天与前7天沽清/销售数据计算沽清率及环比变化，超阈值打标warning=1
--影响说明：输出至 ads_gq_rate_monitor_df，用于日报监控
--修改说明：2026-04-24 增加band字段，修正物料编码关联错误
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

-- ============================================================
-- 中台门店沽清率监控
-- 功能：监控门店维度和门店+菜品维度的沽清率变化
-- 预警：近7天沽清率环比增加 ${gq_rate_increase_threshold} 以上，打标warning=1
-- 参数：${gq_rate_increase_threshold} 默认 0.15（15%）
-- ============================================================
WITH -- 0. 参数设置
params AS 
(
    SELECT  COALESCE(${gq_rate_increase_threshold},0.15) AS threshold_pct -- 阈值，默认0.15
) -- 1. 基础沽清数据（按天、门店、物料）
,tb1 AS 
(
    SELECT  store_code
            ,pos_store_id
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    WHERE   store_name IN (
                SELECT  store_name
                FROM    argo_2.src_feishu_argo_mid_store_df
                WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
                AND     flag = '是'
            ) 
    GROUP BY store_code
             ,pos_store_id
             ,store_name
)
,daily_gq_data AS 
(
    SELECT  adb_time AS calc_date
            ,store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,1 AS gq_qty
            ,0 AS ql_qty
    FROM    (
                --一天多次沽清只算一条
                SELECT  a.store_name
                        ,a.dish_code
                        ,b.pos_store_id AS store_code
                        ,a.dish_name
                        ,a.adb_time
                FROM    (
                            SELECT  MAX(store_name) AS store_name
                                    ,dish_code
                                    ,store_code
                                    ,MAX(dish_name) AS dish_name
                                    ,adb_time
                            FROM    uds.ads_itm_sell_out_increase_di
                            WHERE   ds >= '${today-22}' -- 取最近21天数据（用于计算环比）
                            AND     ds <= '${today-1}'
                            AND     adb_time >= '${today-22}'
                            AND     adb_time <= '${today-1}'
                            AND     store_name IN (
                                        SELECT  store_name
                                        FROM    argo_2.src_feishu_argo_mid_store_df
                                        WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
                                        AND     flag = '是'
                                    ) 
                            GROUP BY dish_code
                                     ,store_code
                                     ,adb_time
                        ) a
                LEFT JOIN tb1  AS b
                ON      a.store_name = b.store_name
            ) tt

    UNION ALL

    SELECT  ds AS calc_date
            ,store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,0 AS gq_qty
            ,1 AS ql_qty
    FROM    (
                SELECT  a.ds
                        ,b.pos_store_id AS store_code
                        ,a.store_name AS store_name
                        ,a.dish_code
                        ,MAX(a.dish_name) AS dish_name
                FROM    cmdm.dim_itm_dish AS a
                JOIN    tb1 AS b
                ON      a.store_name = b.store_name
                WHERE   ds >= '${today-22}' -- 取最近21天数据（用于计算环比）
                AND     ds <= '${today-1}'
                AND     is_sale = 'Y'
                AND     is_delete = 'N'
                GROUP BY a.ds
                         ,b.pos_store_id
                         ,a.dish_code
                         ,a.store_name
                UNION
                SELECT  a.ds
                        ,b.pos_store_id AS store_code
                        ,a.store_name AS store_name
                        ,a.dish_code
                        ,MAX(a.dish_name) AS dish_name
                FROM    cmdm.dim_itm_dish AS a
                JOIN    tb1 AS b
                ON      a.store_name = b.store_name
                WHERE   ds >= '${today-22}' -- 取最近21天数据（用于计算环比）
                AND     ds <= '${today-1}'
                AND     is_sale = 'Y'
                AND     is_delete = 'N'
                GROUP BY a.ds
                         ,b.pos_store_id
                         ,a.dish_code
                         ,a.store_name
            ) tt
    GROUP BY ds
             ,store_code
             ,store_name
             ,dish_code
             ,dish_name
) -- 2. 门店维度：按天聚合
,store_daily AS 
(
    SELECT  calc_date
            ,store_code
            ,store_name
            ,SUM(gq_qty) AS total_gq_qty
            ,SUM(ql_qty) AS total_ql_qty
    FROM    daily_gq_data
    GROUP BY calc_date
             ,store_code
             ,store_name
) -- 3. 门店维度：近7天 vs 前7天
,store_weekly AS 
(
    SELECT  store_code
            ,store_name
            ,SUM(
                CASE    WHEN calc_date >= '${today-7}' AND calc_date <= '${today-1}' THEN total_gq_qty ELSE 0 END
            ) AS recent_gq_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-7}' AND calc_date <= '${today-1}' THEN total_ql_qty ELSE 0 END
            ) AS recent_ql_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-14}' AND calc_date <= '${today-8}' THEN total_gq_qty ELSE 0 END
            ) AS previous_gq_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-14}' AND calc_date <= '${today-8}' THEN total_ql_qty ELSE 0 END
            ) AS previous_ql_qty
    FROM    store_daily
    GROUP BY store_code
             ,store_name
) -- 4. 门店维度：计算沽清率和环比
,store_metrics AS 
(
    SELECT  '${today-1}' AS stat_date
            ,store_code
            ,store_name
            ,recent_gq_qty
            ,recent_ql_qty
            ,previous_gq_qty
            ,previous_ql_qty
            ,ROUND(recent_gq_qty / NULLIF(recent_ql_qty,0),4) AS recent_gq_rate
            ,ROUND(previous_gq_qty / NULLIF(previous_ql_qty,0),4) AS previous_gq_rate
            ,ROUND((recent_gq_qty / NULLIF(recent_ql_qty,0)) - (
                        previous_gq_qty / NULLIF(previous_ql_qty,0)
            ),4) AS gq_rate_change
            ,ROUND((recent_gq_qty / NULLIF(recent_ql_qty,0)) / NULLIF(previous_gq_qty / NULLIF(previous_ql_qty,0),0) - 1,4) AS gq_rate_change_pct
            ,CASE   WHEN (recent_gq_qty / NULLIF(recent_ql_qty,0)) > (
                                previous_gq_qty / NULLIF(previous_ql_qty,0)
                    ) * (
                                1 + (
                                            SELECT  threshold_pct
                                            FROM    params
                                        ) 
                    )
                        AND recent_ql_qty > 0
                        AND previous_ql_qty > 0 THEN 1
                    ELSE 0
            END AS warning
    FROM    store_weekly
    WHERE   recent_ql_qty > 0
) -- 5. 门店+菜品维度：按天聚合
,store_dish_daily AS 
(
    SELECT  calc_date
            ,store_code
            ,store_name
            ,dish_code
            ,MAX(dish_name) AS dish_name
            ,SUM(gq_qty) AS total_gq_qty
            ,SUM(ql_qty) AS total_ql_qty
    FROM    daily_gq_data
    GROUP BY calc_date
             ,store_code
             ,store_name
             ,dish_code
) -- 6. 门店+菜品维度：近7天 vs 前7天
,store_dish_weekly AS 
(
    SELECT  store_code
            ,store_name
            ,dish_code
            ,MAX(dish_name) AS dish_name
            ,SUM(
                CASE    WHEN calc_date >= '${today-7}' AND calc_date <= '${today-1}' THEN total_gq_qty ELSE 0 END
            ) AS recent_gq_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-7}' AND calc_date <= '${today-1}' THEN total_ql_qty ELSE 0 END
            ) AS recent_ql_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-14}' AND calc_date <= '${today-8}' THEN total_gq_qty ELSE 0 END
            ) AS previous_gq_qty
            ,SUM(
                CASE    WHEN calc_date >= '${today-14}' AND calc_date <= '${today-8}' THEN total_ql_qty ELSE 0 END
            ) AS previous_ql_qty
    FROM    store_dish_daily
    GROUP BY store_code
             ,store_name
             ,dish_code
) -- 7. 门店+菜品维度：计算沽清率和环比
,store_dish_metrics AS 
(
    SELECT  '${today-1}' AS stat_date
            ,store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,recent_gq_qty
            ,recent_ql_qty
            ,previous_gq_qty
            ,previous_ql_qty
            ,ROUND(recent_gq_qty / NULLIF(recent_ql_qty,0),4) AS recent_gq_rate
            ,ROUND(previous_gq_qty / NULLIF(previous_ql_qty,0),4) AS previous_gq_rate
            ,ROUND((recent_gq_qty / NULLIF(recent_ql_qty,0)) - (
                        previous_gq_qty / NULLIF(previous_ql_qty,0)
            ),4) AS gq_rate_change
            ,ROUND((recent_gq_qty / NULLIF(recent_ql_qty,0)) / NULLIF(previous_gq_qty / NULLIF(previous_ql_qty,0),0) - 1,4) AS gq_rate_change_pct
            ,CASE   WHEN (recent_gq_qty / NULLIF(recent_ql_qty,0)) - (
                                previous_gq_qty / NULLIF(previous_ql_qty,0)
                    ) > (
                                SELECT  threshold_pct
                                FROM    params
                            ) 
                        AND recent_ql_qty > 0
                        AND previous_ql_qty > 0 THEN 1
                    ELSE 0
            END AS warning
    FROM    store_dish_weekly
    WHERE   recent_ql_qty > 0
) -- 8. 菜品ABC等级（取最新分区）
,band AS 
(
    SELECT  dish_code
            ,MIN(abc_band) AS band
    FROM    argo_2.ads_argo_dish_profit_abcde_di
    WHERE   ds = MAX_PT('argo_2.ads_argo_dish_profit_abcde_di')
    GROUP BY dish_code
) -- 9. 最终输出：门店维度（band为NULL） + 门店+菜品维度（关联band）
INSERT OVERWRITE TABLE argo_2.ads_gq_rate_monitor_df PARTITION (ds = '${today-1}')
SELECT  stat_date
        ,'门店维度' AS dimension
        ,store_code
        ,store_name
        ,CAST(NULL AS STRING) AS dish_code
        ,CAST(NULL AS STRING) AS dish_name
        ,recent_gq_qty
        ,recent_ql_qty
        ,previous_gq_qty
        ,previous_ql_qty
        ,recent_gq_rate
        ,previous_gq_rate
        ,gq_rate_change
        ,gq_rate_change_pct
        ,(
                    SELECT  threshold_pct
                    FROM    params
                )  AS threshold_pct
        ,warning
        ,CAST(NULL AS STRING) AS band -- 门店维度无菜品等级
FROM    store_metrics
UNION ALL
SELECT  stat_date
        ,'门店+菜品维度' AS dimension
        ,store_code
        ,store_name
        ,a.dish_code
        ,dish_name
        ,recent_gq_qty
        ,recent_ql_qty
        ,previous_gq_qty
        ,previous_ql_qty
        ,recent_gq_rate
        ,previous_gq_rate
        ,gq_rate_change
        ,gq_rate_change_pct
        ,(
                    SELECT  threshold_pct
                    FROM    params
                )  AS threshold_pct
        ,warning
        ,COALESCE(band,'E') AS band
FROM    store_dish_metrics a
LEFT JOIN band b
ON      a.dish_code = b.dish_code
