--@exclude_input=alg_prd.src_package_forecast
--@exclude_output=alg_prd.dwd_forecast_dish_package_model_new_hzy_di
--@exclude_input=udi.manual_feishu_jm_store_mapping
--odps sql 
--********************************************************************--
--创建时间:2026-06-12 18:11:00
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_package_model_new_hzy_di PARTITION(ds=${bizdate},source='lgbm3')


WITH store_map AS 
(
    SELECT  store_old_code
            ,store_old_name
            ,store_new_code
            ,store_new_name
    FROM    udi.manual_feishu_jm_store_mapping
)
, pkg_pred AS (
    SELECT
        col0 AS forecast_date,
        store_code,
        package_dish_code,
        single_pred_blend_calibrated AS package_forecast_qty
    FROM alg_prd.src_package_forecast
    WHERE ds = '${bizdate}'
),

hist_raw_b AS (
    SELECT
        DISTINCT 
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.store_name,
        st.package_dish_code,
        st.package_dish_name,
        st.dish_code,
        st.dish_unicode,
        st.dish_name,
        st.area_city_id,
        st.pro_id,
        st.combo_for_psnnum,
        CAST(st.real_qty AS DOUBLE) AS real_qty,
        st.ds,
        st.day_of_week
    FROM alg_prd.dwd_pg_regularly_task_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${month_2}
      AND st.ds <= '${bizdate}'
      AND st.package_dish_code IS NOT NULL
      AND st.dish_unicode IS NOT NULL
),
hist_raw AS (
    SELECT
        store_code,
        max(store_name) AS store_name,
        package_dish_code,
        max(package_dish_name) AS package_dish_name,
        dish_code,
        dish_unicode,
        max(dish_name) AS dish_name,
        area_city_id,
        pro_id,
        combo_for_psnnum,
        max(real_qty) AS real_qty,
        ds,
        day_of_week
    FROM hist_raw_b
    GROUP BY
        store_code,
        package_dish_code,
        dish_code,
        dish_unicode,
        area_city_id,
        pro_id,
        combo_for_psnnum,
        ds,
        day_of_week
),
hist_dish_qty AS (
    SELECT
        store_code,
        package_dish_code,
        dish_code,
        dish_unicode,
        ds,
        SUM(real_qty) AS dish_qty
    FROM hist_raw
    WHERE real_qty IS NOT NULL
      AND real_qty >= 0
    GROUP BY
        store_code,
        package_dish_code,
        dish_code,
        dish_unicode,
        ds
),

pkg_hist_qty AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        SUM(dish_qty) AS package_qty
    FROM hist_dish_qty
    GROUP BY
        store_code,
        package_dish_code,
        ds
),

sale_cnt AS 
(
    SELECT  COALESCE(sm.store_new_code, st.store_code) AS store_code
            ,st.dish_code AS package_dish_code
            ,st.ds
            ,COUNT(DISTINCT st.pos_id) AS package_qty
    FROM    edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
    ON      st.store_code = sm.store_old_code
    WHERE   st.ds >= ${month_2}
    AND     st.ds <= '${bizdate}'
    AND     st.dish_type = '4'
    AND     st.pos_id IN (
                SELECT  pos_id
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= ${month_2}
                AND     ds <= '${bizdate}'
                AND     pay_status = '2'
            )
    GROUP BY COALESCE(sm.store_new_code, st.store_code)
             ,st.dish_code
             ,st.ds
),

hist_ratio AS (
    SELECT
        d.store_code,
        d.package_dish_code,
        d.dish_code,
        d.dish_unicode,
        d.ds,
        CASE
            WHEN s.package_qty > 0 THEN d.dish_qty / s.package_qty
            ELSE NULL
        END AS dish_ratio
    FROM hist_dish_qty d
    JOIN sale_cnt s
        ON d.store_code = s.store_code
       AND d.package_dish_code = s.package_dish_code
       AND d.ds = s.ds
    WHERE s.package_qty > 0
),

dish_base AS (
    SELECT
        store_code,
        store_name,
        package_dish_code,
        package_dish_name,
        dish_code,
        dish_unicode,
        dish_name,
        area_city_id,
        pro_id,
        combo_for_psnnum
    FROM (
        SELECT
            store_code,
            store_name,
            package_dish_code,
            package_dish_name,
            dish_code,
            dish_unicode,
            dish_name,
            area_city_id,
            pro_id,
            combo_for_psnnum,
            ROW_NUMBER() OVER (
                PARTITION BY store_code, package_dish_code, dish_unicode
                ORDER BY ds DESC
            ) AS rn
        FROM hist_raw
    ) t
    WHERE rn = 1
),

alloc_base AS (
    SELECT
        p.forecast_date,
        p.store_code,
        p.package_dish_code,
        p.package_forecast_qty,
        b.store_name,
        b.package_dish_name,
        b.dish_code,
        b.dish_unicode,
        b.dish_name,
        b.area_city_id,
        b.pro_id,
        b.combo_for_psnnum,
        ROW_NUMBER() OVER (
            ORDER BY p.forecast_date, p.store_code, p.package_dish_code, b.dish_unicode
        ) AS alloc_id
    FROM pkg_pred p
    JOIN dish_base b
        ON p.store_code = b.store_code
       AND p.package_dish_code = b.package_dish_code
),

ratio_store_pkg_dish_7d AS (
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_ratio IS NOT NULL
    GROUP BY store_code, package_dish_code, dish_unicode
),

ratio_pkg_dish_7d AS (
    SELECT
        package_dish_code,
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_ratio IS NOT NULL
    GROUP BY package_dish_code, dish_unicode
),

ratio_dish_7d AS (
    SELECT
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_ratio IS NOT NULL
    GROUP BY dish_unicode
),

ratio_store_pkg_dish_full AS (
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE dish_ratio IS NOT NULL
    GROUP BY store_code, package_dish_code, dish_unicode
),

ratio_pkg_dish_full AS (
    SELECT
        package_dish_code,
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE dish_ratio IS NOT NULL
    GROUP BY package_dish_code, dish_unicode
),

ratio_dish_full AS (
    SELECT
        dish_unicode,
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE dish_ratio IS NOT NULL
    GROUP BY dish_unicode
),

ratio_global AS (
    SELECT
        PERCENTILE_APPROX(dish_ratio, 0.5) AS ratio_value
    FROM hist_ratio
    WHERE dish_ratio IS NOT NULL
),

ratio_candidates AS (
    SELECT
        a.alloc_id,
        r.ratio_value,
        'recent_7d_store_pkg_dish' AS ratio_source,
        1 AS priority
    FROM alloc_base a
    JOIN ratio_store_pkg_dish_7d r
        ON a.store_code = r.store_code
       AND a.package_dish_code = r.package_dish_code
       AND a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT
        a.alloc_id,
        r.ratio_value,
        'recent_7d_pkg_dish' AS ratio_source,
        2 AS priority
    FROM alloc_base a
    JOIN ratio_pkg_dish_7d r
        ON a.package_dish_code = r.package_dish_code
       AND a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT
        a.alloc_id,
        r.ratio_value,
        'recent_7d_dish' AS ratio_source,
        3 AS priority
    FROM alloc_base a
    JOIN ratio_dish_7d r
        ON a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT
        a.alloc_id,
        r.ratio_value,
        'full_store_pkg_dish' AS ratio_source,
        4 AS priority
    FROM alloc_base a
    JOIN ratio_store_pkg_dish_full r
        ON a.store_code = r.store_code
       AND a.package_dish_code = r.package_dish_code
       AND a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT
        a.alloc_id,
        r.ratio_value,
        'full_pkg_dish' AS ratio_source,
        5 AS priority
    FROM alloc_base a
    JOIN ratio_pkg_dish_full r
        ON a.package_dish_code = r.package_dish_code
       AND a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT
        a.alloc_id,
        r.ratio_value,
        'full_dish' AS ratio_source,
        6 AS priority
    FROM alloc_base a
    JOIN ratio_dish_full r
        ON a.dish_unicode = r.dish_unicode

    UNION ALL

    SELECT  /*+ MAPJOIN(g) */
            a.alloc_id,
            g.ratio_value,
            'global' AS ratio_source,
            7 AS priority
    FROM alloc_base a
    JOIN ratio_global g
    ON 1 = 1
),

best_ratio AS (
    SELECT
        alloc_id,
        ratio_value,
        ratio_source
    FROM (
        SELECT
            alloc_id,
            ratio_value,
            ratio_source,
            ROW_NUMBER() OVER (
                PARTITION BY alloc_id
                ORDER BY priority ASC
            ) AS rn
        FROM ratio_candidates
        WHERE ratio_value IS NOT NULL
    ) t
    WHERE rn = 1
)

SELECT
    a.store_code,                          -- 门店ID
    a.package_dish_code,                   -- 套餐编码
    a.dish_unicode,                        -- 菜品短编码
    a.forecast_date AS adb_time,          -- 预测日期
    GREATEST(
        a.package_forecast_qty * COALESCE(b.ratio_value, 0),
        0
    ) AS forecast_qty,                    -- 预测销量
        CONCAT(
        '{"pkg_forecast_qty":', CAST(a.package_forecast_qty AS STRING),
        ',"ratio_source":"', COALESCE(b.ratio_source, 'missing_ratio'),
        '","ratio":', CAST(COALESCE(b.ratio_value, 0) AS STRING),
        ',"dish_forecast_qty":', CAST(
            GREATEST(a.package_forecast_qty * COALESCE(b.ratio_value, 0), 0)
            AS STRING
        ),
        '}'
    ) AS calc_log,                        -- 预测日志
    '${bizdate}' AS version                 -- 版本号
FROM alloc_base a
LEFT JOIN best_ratio b
    ON a.alloc_id = b.alloc_id;