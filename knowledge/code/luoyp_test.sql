--odps sql 
--********************************************************************--
--创建时间:2026-03-27 15:09:29
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--




WITH org_mapping AS (
    SELECT
        CAST(store_code AS STRING) AS store_code,
        CAST(store_old_code AS STRING) AS store_old_code,
        CAST(pos_store_id AS STRING) AS pos_store_id,
        TRIM(store_name) AS store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
),

rule_active AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        rule_version
    FROM argo_2_dev.ads_beef_dish_part_rule_di
    WHERE ds = '${bizdate}'
      AND beef_gram_per_serving IS NOT NULL
),

forecast_dish AS (
    SELECT
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        a.dish_unicode,
        a.ds AS biz_date,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    LEFT JOIN org_mapping m1
      ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
      ON a.store_code = m2.store_old_code
    WHERE a.model = 'final'
      AND a.ds = '20260710'
      AND NVL(a.forecast_qty, 0) > 0
    GROUP BY
        NVL(m1.pos_store_id, m2.pos_store_id),
        a.dish_unicode,
        a.ds
)

SELECT
    om.store_code,
    om.store_name,
    f.pos_store_id,
    f.biz_date,
    r.dish_code,
    f.dish_unicode,
    MAX(r.dish_name) AS dish_name,
    r.part_class,
    r.part_code,
    MAX(r.beef_gram_per_serving) AS beef_gram_per_serving,
    ROUND(SUM(f.forecast_qty), 4) AS forecast_qty,
    ROUND(
        SUM(f.forecast_qty * r.beef_gram_per_serving / 1000)
    , 4) AS theory_consume_kg,
    ROUND(
        SUM(f.forecast_qty * r.beef_gram_per_serving / 1000 / 0.95)
    , 4) AS demand_raw_kg
FROM forecast_dish f
JOIN rule_active r
  ON f.pos_store_id = r.pos_store_id
 AND f.dish_unicode = r.dish_unicode
LEFT JOIN org_mapping om
  ON f.pos_store_id = om.pos_store_id
WHERE om.store_name LIKE '%北京%'
GROUP BY
    om.store_code,
    om.store_name,
    f.pos_store_id,
    f.biz_date,
    r.dish_code,
    f.dish_unicode,
    r.part_class,
    r.part_code
ORDER BY
    om.store_name,
    demand_raw_kg DESC
;


--INSERT OVERWRITE TABLE argo_2.ads_beef_order_plan_di PARTITION (ds='${bizdate}')
WITH org_mapping AS (
    -- 门店编码映射：第二段仍用于预测表新旧编码映射、沽清表门店映射、最终门店名称补充
    SELECT
        CAST(store_code AS STRING) AS store_code,
        CAST(store_old_code AS STRING) AS store_old_code,
        CAST(pos_store_id AS STRING) AS pos_store_id,
        TRIM(store_name) AS store_name,
        customer_code,
        CAST(NVL(city_code, 1) AS STRING) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
),

target_store AS (
    -- 当前试点范围：北京 + 天津，中台门店清单
    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name IS NOT NULL
      AND store_name LIKE '%北京%'

    UNION

    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name IS NOT NULL
      AND store_name LIKE '%天津%'
),

rule_active AS (
    -- 第一段已经完成：试点门店过滤、在售过滤、门店级规则覆盖、BOM区域命中、黄卡克重覆盖
    -- 第二段只读取门店-菜品-部位-克重结果，不再重复扫描 dwd_dish_status_df / BOM 表
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        rule_version
    FROM argo_2.ads_beef_dish_part_rule_di
    WHERE ds = '${bizdate}'
      AND beef_gram_per_serving IS NOT NULL
),

rule_scope AS (
    -- 菜品预测、沽清、历史销量均使用去重后的门店-菜品范围驱动，避免三拼/四拼多部位导致预测量重复放大
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
    FROM rule_active
),

rule_part_class_scope AS (
    -- 历史经营白名单需要区分 explicit/substitute/other，但同一菜品同一part_class只保留一行
    SELECT DISTINCT
        pos_store_id,
        dish_unicode,
        part_class
    FROM rule_active
),

store_main_part_forbid AS (
    -- 门店主部位禁用配置：北京十一店不售卖吊龙
    SELECT
        '100995' AS store_code,
        '吊龙' AS part_code,
        '20200101' AS effective_start_date,
        '20991231' AS effective_end_date,
        1 AS is_active
),

forecast_dish AS (
    SELECT
        COALESCE(a.store_code, '__UNKNOWN__') AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        a.dish_unicode,
        a.ds AS biz_date,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.model = 'final'
      AND a.ds > '${bizdate}'
      AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
      AND NVL(a.forecast_qty, 0) >= 0
    GROUP BY
        COALESCE(a.store_code, '__UNKNOWN__'),
        NVL(m1.pos_store_id, m2.pos_store_id),
        a.dish_unicode,
        a.ds
),
-- 只保留第一段规则表已经命中的鲜牛肉相关菜品预测
forecast_dish_valid AS (
    SELECT
        rs.store_code,
        f.pos_store_id,
        f.dish_unicode,
        f.biz_date,
        f.forecast_qty
    FROM forecast_dish f
    JOIN rule_scope rs
      ON f.pos_store_id = rs.pos_store_id
     AND f.dish_unicode = rs.dish_unicode
    WHERE f.pos_store_id <> 'C133532EFC000000A60000000016E000'
),

target_dish AS (
    -- 使用去重后的 rule_scope 取目标菜品，避免多部位菜品在沽清/历史销量阶段重复放大
    SELECT DISTINCT
        f.pos_store_id,
        f.store_code,
        rs.dish_code,
        f.dish_unicode
    FROM forecast_dish_valid f
    JOIN rule_scope rs
      ON f.pos_store_id = rs.pos_store_id
     AND f.dish_unicode = rs.dish_unicode
),
dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -51, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_unicode IS NOT NULL
),
calendar_day_type_hist AS (
    SELECT
        biz_date,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_day_type_hist_50d AS (
    -- 近50天历史日期类型：专门用于中位数/最大值等稳健锚点
    SELECT
        biz_date,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_weekday_hist AS (
    SELECT
        biz_date,
        week_day
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_day_type_future AS (
    SELECT
        biz_date,
        week_day,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' THEN 'holiday'
            WHEN date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS demand_day_level
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') > '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    ) t
    WHERE rn = 1
),
future_date_profile_base AS (
    -- 未来预测日期基础画像：先做去重，后面再识别节假日首日
    SELECT DISTINCT
        biz_date,
        week_day,
        day_type,
        peak_day_type,
        demand_day_level
    FROM calendar_day_type_future
),
future_date_profile AS (
    -- 未来预测日期统一画像：后续高低峰、周几、库存流水校准都统一使用这里
    -- is_holiday_start = 1 表示节假日首日；用于首日大开货量放开逻辑
    SELECT
        f.biz_date,
        f.week_day,
        f.day_type,
        f.peak_day_type,
        f.demand_day_level,
        CASE
            WHEN f.demand_day_level = 'holiday'
             AND COALESCE(p.demand_day_level, 'normal') <> 'holiday'
            THEN 1
            ELSE 0
        END AS is_holiday_start
    FROM future_date_profile_base f
    LEFT JOIN future_date_profile_base p
      ON p.biz_date = TO_CHAR(DATEADD(TO_DATE(f.biz_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
),
forecast_day_type AS (
    SELECT DISTINCT
        f.store_code,
        f.pos_store_id,
        f.dish_unicode,
        f.biz_date,
        p.week_day,
        COALESCE(p.day_type, 'normal') AS day_type
    FROM forecast_dish_valid f
    LEFT JOIN future_date_profile p
      ON f.biz_date = p.biz_date
),
-- 业务规则：
-- 1. 业务日仍按 08:00 到次日 08:00：DATEADD(create_time, -8, 'hh')， 实际自然时钟 22:00（含）以后允许沽清，不纳入沽清损失修正
-- 2. 22:00 前创建但取消超过 22:00 的，损失窗口最多截断到实际 21:59，有效沽清窗口至少 30 分钟，过滤短暂误操作/临时调整噪音
-- 3. baseline 基于历史真实卖出且非沽清窗口内的小时构建
sellout_event_raw AS (
    SELECT
        x.store_code,
        x.pos_store_id,
        x.dish_unicode,
        x.biz_date,

        CASE
            -- 实际自然时钟 22:00~次日07:59 创建的沽清，不参与修正
            WHEN x.create_actual_min >= 22 * 60
              OR x.create_actual_min < 8 * 60
            THEN NULL
            -- 只有实际 08:00~21:59 创建的沽清参与修正
            ELSE x.create_biz_min
        END AS sellout_start_min,

        CASE
            -- 实际自然时钟 22:00~次日07:59 创建的沽清，不参与修正
            WHEN x.create_actual_min >= 22 * 60
              OR x.create_actual_min < 8 * 60
            THEN NULL
            -- 未取消，默认持续到实际 21:59
            WHEN x.cancle_time IS NULL THEN 14 * 60 - 1
            -- 取消跨业务日，截断到实际 21:59
            WHEN x.cancel_biz_date > x.biz_date THEN 14 * 60 - 1
            -- 取消时间落在实际 22:00~次日07:59，截断到实际 21:59
            WHEN x.cancel_actual_min >= 22 * 60
              OR x.cancel_actual_min < 8 * 60
            THEN 14 * 60 - 1
            -- 否则使用取消时间对应的业务日分钟
            ELSE x.cancel_biz_min
        END AS sellout_end_min

    FROM (
        SELECT
            s.store_code,
            NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
            t.dish_unicode,
            s.create_time,
            s.cancle_time,
            -- 业务日：08:00 到次日 08:00
            TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,
            -- 实际自然时钟分钟： 00:00 = 0，08:00 = 480，22:00 = 1320
            CAST(SUBSTR(CAST(s.create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(s.create_time AS STRING), 15, 2) AS BIGINT) AS create_actual_min,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    CAST(SUBSTR(CAST(s.cancle_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(s.cancle_time AS STRING), 15, 2) AS BIGINT)
                ELSE NULL
            END AS cancel_actual_min,
            -- 业务日时间轴分钟：实际 08:00 = 0 ，实际 21:59 = 839，实际 22:00 = 840 ，实际 00:00 = 960，归属前一业务日，实际 07:59 = 1439，归属前一业务日
            CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT) AS create_biz_min,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    TO_CHAR(DATEADD(s.cancle_time, -8, 'hh'), 'yyyymmdd')
                ELSE NULL
            END AS cancel_biz_date,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                ELSE NULL
            END AS cancel_biz_min

        FROM uds.ads_itm_sell_out_increase_di s
        LEFT JOIN org_mapping m1
          ON s.store_code = m1.store_code
        LEFT JOIN org_mapping m2
          ON s.store_code = m2.store_old_code
        JOIN target_dish t
          ON NVL(m1.pos_store_id, m2.pos_store_id) = t.pos_store_id
         AND s.dish_code = t.dish_code
        WHERE s.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
          AND s.ds <= '${bizdate}'
          AND s.create_time IS NOT NULL
          -- 仍然按业务日过滤历史范围
          AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
              >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')

          AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
              <= '${bizdate}'
    ) x
),
sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min
    FROM sellout_event_raw
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min

      -- 过滤短暂沽清/误操作噪音：有效窗口至少 30 分钟
      AND sellout_end_min - sellout_start_min + 1 >= 30
),
sellout_event_tagged AS (
    SELECT
        e.store_code,
        e.pos_store_id,
        e.dish_unicode,
        e.biz_date,
        e.sellout_start_min,
        e.sellout_end_min,

        -- 用当前行之前的最大结束时间判断是否重叠/相邻，比只看上一行 LAG(end_min) 更稳
        MAX(e.sellout_end_min) OVER (
            PARTITION BY e.pos_store_id, e.dish_unicode, e.biz_date
            ORDER BY e.sellout_start_min, e.sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS prev_max_end_min
    FROM sellout_event_valid e
),
sellout_event_grouped AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min,

        SUM(
            CASE
                WHEN prev_max_end_min IS NULL THEN 1
                WHEN sellout_start_min <= prev_max_end_min + 1 THEN 0
                ELSE 1
            END
        ) OVER (
            PARTITION BY pos_store_id, dish_unicode, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),
sellout_window AS (
    -- 合并同一天内、同门店、同菜品重叠或相邻的多段沽清窗口，避免重复计算损失
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_unicode,
        biz_date,
        grp_id
),
sellout_day_flag AS (
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        1 AS is_sellout
    FROM sellout_window
),
actual_hourly_sale AS (
    SELECT
        o.store_code,
        o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT) AS hour_of_day,
        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS observed_hourly_qty
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN target_dish t
      ON o.pos_store_id = t.pos_store_id
     AND d.dish_unicode = t.dish_unicode
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND o.ds <= '${bizdate}'
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd')
          >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd')
          <= '${bizdate}'
    GROUP BY
        o.store_code,
        o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd'),
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT)
),
actual_hourly_tagged AS (
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.biz_date,
        a.hour_of_day,
        a.observed_hourly_qty,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM actual_hourly_sale a
    LEFT JOIN calendar_day_type_hist c
      ON a.biz_date = c.biz_date
),
actual_daily_tagged AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        day_type,
        SUM(observed_hourly_qty) AS observed_qty
    FROM actual_hourly_tagged
    GROUP BY
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        day_type
),
actual_hourly_non_sellout AS (
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.biz_date,
        a.hour_of_day,
        a.day_type,
        a.observed_hourly_qty
    FROM actual_hourly_tagged a
    LEFT JOIN sellout_window s
      ON s.pos_store_id = a.pos_store_id
     AND s.dish_unicode = a.dish_unicode
     AND s.biz_date = a.biz_date
     AND LEAST(s.sellout_end_min, a.hour_of_day * 60 + 59)
         >= GREATEST(s.sellout_start_min, a.hour_of_day * 60)
    WHERE s.pos_store_id IS NULL
),
baseline_store_offset_days AS (
    -- 卖出小时均值：仅基于历史上真实卖出的非沽清小时构建 baseline
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.day_type,
        a.hour_of_day,
        COUNT(DISTINCT a.biz_date) AS sample_days,
        AVG(a.observed_hourly_qty) AS baseline_hourly_qty
    FROM actual_hourly_non_sellout a
    GROUP BY
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.day_type,
        a.hour_of_day
),
sellout_window_tagged AS (
    SELECT
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.sellout_start_min,
        s.sellout_end_min,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM sellout_window s
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
),
sellout_daily_loss AS (
    -- 用非沽清小时 baseline 估算沽清窗口内的少卖量
    SELECT
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.day_type,
        SUM(
            CASE
                WHEN NVL(b.sample_days, 0) >= 3
                 AND LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                     >= GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                THEN NVL(b.baseline_hourly_qty, 0)
                     * (
                         LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                         - GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                         + 1
                       ) / 60.0
                ELSE 0
            END
        ) AS lost_qty_raw
    FROM sellout_window_tagged s
    LEFT JOIN baseline_store_offset_days b
      ON s.pos_store_id = b.pos_store_id
     AND s.dish_unicode = b.dish_unicode
     AND s.day_type = b.day_type
    GROUP BY
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.day_type
),
daily_obs_lost_key AS (
    SELECT
        pos_store_id,
        dish_unicode,
        biz_date,
        day_type
    FROM actual_daily_tagged

    UNION

    SELECT
        pos_store_id,
        dish_unicode,
        biz_date,
        day_type
    FROM sellout_daily_loss
),

daily_obs_lost AS (
    -- 当日估算少卖量最高不超过实际观察销量的 60%
    -- 对于全天沽清但实际销量为 0 的菜品，不承担少卖损失量，仅作为 sellout 标记参与风险识别
    SELECT
        COALESCE(a.store_code, l.store_code) AS store_code,
        k.pos_store_id,
        k.dish_unicode,
        k.biz_date,
        k.day_type,
        NVL(a.observed_qty, 0) AS observed_qty,
        CASE
            WHEN NVL(l.lost_qty_raw, 0) > NVL(a.observed_qty, 0) * 0.6
            THEN NVL(a.observed_qty, 0) * 0.6
            ELSE NVL(l.lost_qty_raw, 0)
        END AS lost_qty_capped,
        NVL(s.is_sellout, CASE WHEN l.biz_date IS NOT NULL THEN 1 ELSE 0 END) AS is_sellout
    FROM daily_obs_lost_key k
    LEFT JOIN actual_daily_tagged a
      ON k.pos_store_id = a.pos_store_id
     AND k.dish_unicode = a.dish_unicode
     AND k.biz_date = a.biz_date
     AND k.day_type = a.day_type
    LEFT JOIN sellout_daily_loss l
      ON k.pos_store_id = l.pos_store_id
     AND k.dish_unicode = l.dish_unicode
     AND k.biz_date = l.biz_date
     AND k.day_type = l.day_type
    LEFT JOIN sellout_day_flag s
      ON k.pos_store_id = s.pos_store_id
     AND k.dish_unicode = s.dish_unicode
     AND k.biz_date = s.biz_date
),
dish_correction_factor AS (
    -- 考虑售罄损失之后，真实需求相对实际销量的放大倍数
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        day_type,
        COUNT(DISTINCT biz_date) AS sample_days,
        COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) AS sellout_days,
        SUM(observed_qty) AS observed_qty_sum,
        SUM(lost_qty_capped) AS lost_qty_sum,
        CASE
            WHEN SUM(observed_qty) <= 0 THEN 1.0
            ELSE (SUM(observed_qty) + SUM(lost_qty_capped)) / SUM(observed_qty)
        END AS factor_raw,
        CASE
            WHEN COUNT(DISTINCT biz_date) < 7 THEN 0.0
            WHEN COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date) < 0.10 THEN 0.0
            ELSE LEAST(
                1.0,
                COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date)
            )
        END AS sellout_risk_score
    FROM daily_obs_lost
    GROUP BY
        store_code,
        pos_store_id,
        dish_unicode,
        day_type
),
forecast_dish_corr AS (
    -- 未来预测做售罄修正
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        f.dish_unicode,
        fd.week_day,
        f.forecast_qty AS forecast_qty_raw,
        NVL(c.sellout_risk_score, 0.0) AS sellout_risk_score,
        ROUND(
            f.forecast_qty
            * (
                1
                + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END
                    - 1
                )
            )
        , 6) AS forecast_qty_corr,

        ROUND(
            f.forecast_qty
            * (
                1
                + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END
                    - 1
                )
            )
            - f.forecast_qty
        , 6) AS sellout_uplift_qty
    FROM forecast_dish_valid f
    LEFT JOIN forecast_day_type fd
      ON f.pos_store_id = fd.pos_store_id
     AND f.dish_unicode = fd.dish_unicode
     AND f.biz_date = fd.biz_date
    LEFT JOIN dish_correction_factor c
      ON f.pos_store_id = c.pos_store_id
     AND f.dish_unicode = c.dish_unicode
     AND COALESCE(fd.day_type, 'normal') = c.day_type
),
forecast_rule_match AS (
    -- 预测结果匹配到门店粒度规则；rule_active 已经处理了门店特例覆盖通用规则，因此不再需要 OR JOIN 和优先级排序
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        f.week_day,
        r.dish_code,
        f.dish_unicode,
        f.forecast_qty_raw,
        f.forecast_qty_corr,
        f.sellout_risk_score,
        f.sellout_uplift_qty,
        r.part_class,
        r.part_code,
        r.beef_gram_per_serving,
        r.rule_version,
        1 AS rn
    FROM forecast_dish_corr f
    JOIN rule_active r
      ON f.pos_store_id = r.pos_store_id
     AND f.dish_unicode = r.dish_unicode
),
dish_recent_sale_weekday_whitelist AS (
    -- 部位门店真实经营白名单：用历史真实销量判断该门店在同week_day是否稳定经营该部位菜品
    -- 先对 rule_active 去重到 pos_store_id + dish_unicode + part_class，避免多部位菜品重复放大销量
    SELECT
        b.pos_store_id,
        b.dish_unicode,
        c.week_day,
        r.part_class,
        COUNT(DISTINCT CASE
            WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
            THEN b.ds
            ELSE NULL
        END) AS sale_days,
        SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM argo_2.dwd_forecast_dish_basedata_df b
    JOIN calendar_weekday_hist c
      ON b.ds = c.biz_date
    JOIN rule_part_class_scope r
      ON b.pos_store_id = r.pos_store_id
     AND b.dish_unicode = r.dish_unicode
    WHERE b.ds <= '${bizdate}'
      AND b.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
      AND b.dish_unicode IS NOT NULL
    GROUP BY
        b.pos_store_id,
        b.dish_unicode,
        r.part_class,
        c.week_day
    HAVING
        (
            r.part_class IN ('explicit', 'substitute')
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE)
 > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 2
        )
        OR
        (
            r.part_class = 'other'
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 3
        )
),
force_pass_dish_whitelist AS (
-- 北京新八十六店：近期新售卖、历史无销量的菜品，允许进入预测映射
    SELECT
        '6C48433B70A98302000163E32A492048' AS pos_store_id,
        '1003930' AS dish_unicode,
        'new_sale_no_history' AS pass_reason,
        '20250601' AS effective_start_date,
        '20991231' AS effective_end_date,
        1 AS is_active
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1003929',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1009306',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1009307',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
),
forecast_rule_match_valid AS (
    SELECT
        f.*
    FROM forecast_rule_match f

    LEFT JOIN dish_recent_sale_weekday_whitelist h
      ON f.pos_store_id = h.pos_store_id
     AND f.dish_unicode = h.dish_unicode
     AND f.week_day = h.week_day
     AND f.part_class = h.part_class

    LEFT JOIN force_pass_dish_whitelist nw
      ON f.pos_store_id = nw.pos_store_id
     AND f.dish_unicode = nw.dish_unicode
     AND nw.is_active = 1
     AND '${bizdate}' BETWEEN nw.effective_start_date AND nw.effective_end_date

    LEFT JOIN store_main_part_forbid forb
      ON f.store_code = forb.store_code
     AND f.part_code = forb.part_code
     AND forb.is_active = 1
     AND '${bizdate}' BETWEEN forb.effective_start_date AND forb.effective_end_date

    WHERE f.rn = 1
      AND forb.part_code IS NULL
      AND (
            h.dish_unicode IS NOT NULL      -- 历史有销量，按原逻辑通过
         OR nw.dish_unicode IS NOT NULL     -- 新售菜品，强制通过
      )
),
forecast_correction_summary AS (
    -- 按门店+业务日汇总售罄修正结果得到修正系数
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        ROUND(
            CASE
                WHEN SUM(forecast_qty_raw) <= 0 THEN 1.0
                WHEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw) > 1.0
                THEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw)
                ELSE 1.0
            END
        , 6) AS sellout_factor,
        ROUND(AVG(sellout_risk_score), 6) AS sellout_risk_score
    FROM forecast_rule_match_valid
    GROUP BY
        store_code,
        pos_store_id,
        biz_date
),
part_demand_raw AS (
    -- 原始预测和售罄修正后预测各部位备货需求公斤数
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        dish_code,
        dish_unicode,
        part_class,
        part_code,
        forecast_qty_raw,
        ROUND(
            forecast_qty_raw * NVL(beef_gram_per_serving, 0) / 1000 / 0.95
        , 6) AS demand_raw_kg,
        rule_version
    FROM forecast_rule_match_valid
),
part_agg AS (
    -- 聚合成主部位+other
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        MAX(rule_version) AS rule_version,

        SUM(CASE WHEN part_class = 'explicit' AND part_code = '嫩肉' THEN demand_raw_kg ELSE 0 END) AS tender_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'explicit' AND part_code = '肥胼' THEN demand_raw_kg ELSE 0 END) AS fat_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'explicit' AND part_code = '吊龙' THEN demand_raw_kg ELSE 0 END) AS dragon_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'substitute' THEN demand_raw_kg ELSE 0 END) AS substitute_total_raw_kg,
        SUM(CASE WHEN part_class = 'other' THEN demand_raw_kg ELSE 0 END) AS other_raw_unconstrained_kg,

        ROUND(SUM(demand_raw_kg), 6) AS forecast_raw_total_kg
    FROM part_demand_raw
    GROUP BY store_code, pos_store_id, biz_date
),
main_part_available AS (
    SELECT
        p.store_code,
        p.pos_store_id,
        p.biz_date,

        CASE WHEN SUM(CASE WHEN forb.part_code = '嫩肉' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS tender_available,
        CASE WHEN SUM(CASE WHEN forb.part_code = '肥胼' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS fat_available,
        CASE WHEN SUM(CASE WHEN forb.part_code = '吊龙' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS dragon_available,

        (
            CASE WHEN SUM(CASE WHEN forb.part_code = '嫩肉' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 2.0
            + CASE WHEN SUM(CASE WHEN forb.part_code = '肥胼' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 1.0
            + CASE WHEN SUM(CASE WHEN forb.part_code = '吊龙' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 1.0
        ) AS main_part_weight_sum
    FROM part_agg p
    LEFT JOIN store_main_part_forbid forb
      ON p.store_code = forb.store_code
     AND forb.is_active = 1
     AND '${bizdate}' BETWEEN forb.effective_start_date AND forb.effective_end_date
    GROUP BY
        p.store_code,
        p.pos_store_id,
        p.biz_date
),
main_raw AS (
    -- substitute按门店可用主部位动态分摊；默认 2:1:1，禁用部位不参与分摊
    SELECT
        p.store_code,
        p.pos_store_id,
        p.biz_date,
        p.rule_version,
        a.tender_available,
        a.fat_available,
        a.dragon_available,
        a.main_part_weight_sum,

        p.tender_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.tender_available = 1 AND a.main_part_weight_sum > 0
                THEN 2.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_tender_raw_unconstrained_kg,

        p.fat_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.fat_available = 1 AND a.main_part_weight_sum > 0
                THEN 1.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_fat_raw_unconstrained_kg,

        p.dragon_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.dragon_available = 1 AND a.main_part_weight_sum > 0
                THEN 1.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_dragon_raw_unconstrained_kg,

        p.other_raw_unconstrained_kg,
        p.forecast_raw_total_kg
    FROM part_agg p
    LEFT JOIN main_part_available a
      ON p.pos_store_id = a.pos_store_id
     AND p.biz_date = a.biz_date
),
other_part_raw AS (
    -- 其他部位明细
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        part_code,
        SUM(demand_raw_kg) AS raw_unconstrained_kg
    FROM part_demand_raw
    WHERE part_class = 'other'
    GROUP BY store_code, pos_store_id, biz_date, part_code
),
--鲜牛肉总量并生成三种方案
total_cap AS (
    SELECT
        pos_store_id,
        biz_date,
        MAX(material_base_unit_code) AS material_base_unit_code,
        SUM(CAST(forecast_qty AS DOUBLE)) AS total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds = '${bizdate}'
      AND `type` = 'dish'
      AND material_code = '1000538'
      AND biz_date > '${bizdate}'
      AND biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    GROUP BY pos_store_id, biz_date
),
inventory_flow_sales_raw_50d AS (
    -- 近50天库存流水销售出库明细，先统一切业务日；用于中位数/最大值历史容量锚点
    SELECT
        a.shop_id AS pos_store_id,
        a.shop_name AS store_name,
        a.material_code,
        IF(
            CAST(SUBSTR(CAST(a.change_time AS STRING), 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')
        ) AS biz_date,
        NVL(a.change_amount, 0) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    JOIN target_store ts
      ON TRIM(a.shop_name) = ts.store_name
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_type = 'REDUCE_SALE'
      AND a.material_code = '1000538'
),
inventory_flow_sales_50d AS (
    -- 近50天库存流水销售出库，按业务日聚合；只用业务日过滤，避免自然日边界漏数
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,
        biz_date,
        ABS(ROUND(SUM(change_amount), 2)) AS inventory_flow_sale_kg
    FROM inventory_flow_sales_raw_50d
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        material_code,
        biz_date
),
inventory_flow_sales_7d AS (
    -- 近7天库存流水销售出库，按业务日聚合；用于高峰/低峰总量校准因子和统计值
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,
        biz_date,
        ABS(ROUND(SUM(change_amount), 2)) AS inventory_flow_sale_kg
    FROM inventory_flow_sales_raw_50d
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        material_code,
        biz_date
),
inventory_flow_sales_tagged_50d AS (
    -- 近50天库存流水按历史日期类型打标
    SELECT
        s.pos_store_id,
        s.store_name,
        s.material_code,
        s.biz_date,
        s.inventory_flow_sale_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM inventory_flow_sales_50d s
    LEFT JOIN calendar_day_type_hist_50d c
      ON s.biz_date = c.biz_date
),
inventory_flow_robust_stat_50d AS (
    -- 近50天库存流水中位数/最大值：用于节假日和高峰上限锚点
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,

        COUNT(DISTINCT CASE WHEN day_type = 'peak' THEN biz_date END) AS high_peak_50d_sample_days,
        COUNT(DISTINCT CASE WHEN day_type = 'normal' THEN biz_date END) AS low_peak_50d_sample_days,

        PERCENTILE_APPROX(
            CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg END,
            0.5
        ) AS high_peak_inventory_flow_median_50d_kg,

        MAX(
            CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg END
        ) AS high_peak_inventory_flow_max_50d_kg,

        PERCENTILE_APPROX(
            CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg END,
            0.5
        ) AS low_peak_inventory_flow_median_50d_kg,

        MAX(
            CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg END
        ) AS low_peak_inventory_flow_max_50d_kg
    FROM inventory_flow_sales_tagged_50d
    WHERE inventory_flow_sale_kg > 0
    GROUP BY
        pos_store_id,
        material_code
),
hist_total_cap AS (
    -- 历史预测总量：dwd_forecast_dish_sale_data_df 的 ds 是业务日(today-1)，预测的是 today+1，所以历史实际 biz_date 对齐历史 ds + 2 的预测结果
    SELECT
        pos_store_id,
        biz_date,
        SUM(CAST(forecast_qty AS DOUBLE)) AS hist_total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -9, 'dd'), 'yyyymmdd')
      AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
      AND `type` = 'dish'
      AND material_code = '1000538'
      AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'), 2, 'dd'), 'yyyymmdd')
      AND biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        biz_date
),
inventory_flow_hist_base_7d AS (
    -- 近7天库存流水销售出库与历史同口径预测总量对齐
    SELECT
        s.pos_store_id,
        s.store_name,
        s.material_code,
        s.biz_date,
        s.inventory_flow_sale_kg,
        h.hist_total_cap_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM inventory_flow_sales_7d s
    LEFT JOIN hist_total_cap h
      ON s.pos_store_id = h.pos_store_id
     AND s.biz_date = h.biz_date
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
    WHERE s.inventory_flow_sale_kg > 0
      AND NVL(h.hist_total_cap_kg, 0) > 0
),
inventory_flow_bias_7d AS (
    -- 近7天库存流水因子：库存流水销售出库 / 历史预测总量
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,

        CASE
            WHEN SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
            ELSE SUM(CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg ELSE 0 END)
                 / SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END)
        END AS high_peak_inventory_flow_factor_7d_raw,

        CASE
            WHEN SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
            ELSE SUM(CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg ELSE 0 END)
                 / SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END)
        END AS low_peak_inventory_flow_factor_7d_raw,

        AVG(CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg END) AS high_peak_inventory_flow_avg_7d_kg,
        AVG(CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg END) AS low_peak_inventory_flow_avg_7d_kg,

        COUNT(DISTINCT CASE WHEN day_type = 'peak' THEN biz_date END) AS high_peak_inventory_flow_sample_days_7d,
        COUNT(DISTINCT CASE WHEN day_type = 'normal' THEN biz_date END) AS low_peak_inventory_flow_sample_days_7d,

        SUM(CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg ELSE 0 END) AS high_peak_inventory_flow_sum_7d_kg,
        SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) AS high_peak_hist_pred_sum_7d_kg,

        SUM(CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg ELSE 0 END) AS low_peak_inventory_flow_sum_7d_kg,
        SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) AS low_peak_hist_pred_sum_7d_kg
    FROM inventory_flow_hist_base_7d
    GROUP BY
        pos_store_id,
        material_code
),
total_cap_calibration_raw AS (
    -- 近7天库存流水口径校准：库存流水销售出库 / 历史同口径预测总量
    SELECT
        c.pos_store_id,
        c.biz_date,
        c.material_base_unit_code,
        c.total_cap_kg,

        ib7.high_peak_inventory_flow_factor_7d_raw AS high_peak_bias_factor_raw,
        ib7.low_peak_inventory_flow_factor_7d_raw AS low_peak_bias_factor_raw,

        ib7.high_peak_inventory_flow_avg_7d_kg AS high_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_median_50d_kg
            ELSE ib7.high_peak_inventory_flow_avg_7d_kg
        END AS high_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_max_50d_kg
            ELSE ib7.high_peak_inventory_flow_avg_7d_kg
        END AS high_peak_stock_flow_max_kg,

        ib7.low_peak_inventory_flow_avg_7d_kg AS low_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_median_50d_kg
            ELSE ib7.low_peak_inventory_flow_avg_7d_kg
        END AS low_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_max_50d_kg
            ELSE ib7.low_peak_inventory_flow_avg_7d_kg
        END AS low_peak_stock_flow_max_kg,

        NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) AS high_peak_sample_days,
        NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) AS low_peak_sample_days,
        NVL(r.high_peak_50d_sample_days, 0) AS high_peak_50d_sample_days,
        NVL(r.low_peak_50d_sample_days, 0) AS low_peak_50d_sample_days,

        ib7.high_peak_inventory_flow_sum_7d_kg AS high_peak_stock_flow_sum_kg,
        ib7.high_peak_hist_pred_sum_7d_kg AS high_peak_hist_pred_sum_kg,
        ib7.low_peak_inventory_flow_sum_7d_kg AS low_peak_stock_flow_sum_kg,
        ib7.low_peak_hist_pred_sum_7d_kg AS low_peak_hist_pred_sum_kg,

        ib7.high_peak_inventory_flow_avg_7d_kg AS recent_7d_high_peak_stock_flow_avg_kg,
        ib7.low_peak_inventory_flow_avg_7d_kg AS recent_7d_low_peak_stock_flow_avg_kg,
        NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) AS recent_7d_high_peak_sale_days,
        NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) AS recent_7d_low_peak_sale_days,

        p.week_day,
        COALESCE(p.day_type, 'normal') AS day_type,
        COALESCE(p.peak_day_type, '低峰日') AS peak_day_type,
        COALESCE(p.demand_day_level, 'normal') AS demand_day_level,
        NVL(p.is_holiday_start, 0) AS is_holiday_start,

        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            -- 高峰日/节假日：使用近7天高峰库存流水因子
            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) >= 2
             AND NVL(ib7.high_peak_hist_pred_sum_7d_kg, 0) >= 5
             AND NVL(ib7.high_peak_inventory_flow_sum_7d_kg, 0) > 0
            THEN ib7.high_peak_inventory_flow_factor_7d_raw

            -- 低峰日：使用近7天低峰库存流水因子
            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) >= 3
             AND NVL(ib7.low_peak_hist_pred_sum_7d_kg, 0) >= 5
             AND NVL(ib7.low_peak_inventory_flow_sum_7d_kg, 0) > 0
            THEN ib7.low_peak_inventory_flow_factor_7d_raw

            ELSE NULL
        END AS stock_flow_factor_raw,

        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            -- 高峰日/节假日：使用近7天高峰库存流水均值
            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) >= 2
             AND NVL(ib7.high_peak_inventory_flow_avg_7d_kg, 0) > 0
            THEN ib7.high_peak_inventory_flow_avg_7d_kg

            -- 低峰日：使用近7天低峰库存流水均值
            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) >= 3
             AND NVL(ib7.low_peak_inventory_flow_avg_7d_kg, 0) > 0
            THEN ib7.low_peak_inventory_flow_avg_7d_kg

            ELSE NULL
        END AS stock_flow_stat_ref_kg,

        CASE
            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) >= 2
            THEN 1
            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) >= 3
            THEN 1
            ELSE 0
        END AS is_recent_trend_up,

        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN 'no_future_pred'

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) >= 2
             AND NVL(ib7.high_peak_hist_pred_sum_7d_kg, 0) >= 5
             AND NVL(ib7.high_peak_inventory_flow_avg_7d_kg, 0) > 0
            THEN 'use_high_peak_inventory_flow_7d_bias_and_stat_ds_plus_2'

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(ib7.high_peak_inventory_flow_sample_days_7d, 0) >= 2
             AND NVL(ib7.high_peak_hist_pred_sum_7d_kg, 0) >= 5
            THEN 'use_high_peak_inventory_flow_7d_bias_only_ds_plus_2'

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) >= 3
             AND NVL(ib7.low_peak_hist_pred_sum_7d_kg, 0) >= 5
             AND NVL(ib7.low_peak_inventory_flow_avg_7d_kg, 0) > 0
            THEN 'use_low_peak_inventory_flow_7d_bias_and_stat_ds_plus_2'

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(ib7.low_peak_inventory_flow_sample_days_7d, 0) >= 3
             AND NVL(ib7.low_peak_hist_pred_sum_7d_kg, 0) >= 5
            THEN 'use_low_peak_inventory_flow_7d_bias_only_ds_plus_2'

            ELSE 'fallback_1_0'
        END AS stock_flow_factor_reason

    FROM total_cap c
    LEFT JOIN inventory_flow_bias_7d ib7
      ON c.pos_store_id = ib7.pos_store_id
     AND ib7.material_code = '1000538'
    LEFT JOIN inventory_flow_robust_stat_50d r
      ON c.pos_store_id = r.pos_store_id
     AND r.material_code = '1000538'
    LEFT JOIN future_date_profile p
      ON c.biz_date = p.biz_date
),
total_cap_calibration AS (
    -- 对偏差因子做上线可用截断；当前仍控制在0.8~1.2
    -- 注意：均值/偏差因子来自近7天库存流水；中位数/最大值来自近50天库存流水。
    SELECT
        pos_store_id,
        biz_date,
        material_base_unit_code,
        total_cap_kg,

        week_day,
        day_type,
        peak_day_type,
        demand_day_level,
        is_holiday_start,

        high_peak_bias_factor_raw,
        low_peak_bias_factor_raw,

        high_peak_stock_flow_avg_kg,
        high_peak_stock_flow_median_kg,
        high_peak_stock_flow_max_kg,
        low_peak_stock_flow_avg_kg,
        low_peak_stock_flow_median_kg,
        low_peak_stock_flow_max_kg,

        high_peak_sample_days,
        low_peak_sample_days,
        high_peak_50d_sample_days,
        low_peak_50d_sample_days,

        high_peak_stock_flow_sum_kg,
        high_peak_hist_pred_sum_kg,
        low_peak_stock_flow_sum_kg,
        low_peak_hist_pred_sum_kg,

        recent_7d_high_peak_stock_flow_avg_kg,
        recent_7d_low_peak_stock_flow_avg_kg,
        recent_7d_high_peak_sale_days,
        recent_7d_low_peak_sale_days,
        is_recent_trend_up,

        stock_flow_factor_raw,
        stock_flow_stat_ref_kg,

        CASE
            WHEN stock_flow_factor_raw IS NULL THEN 1.0
            WHEN stock_flow_factor_raw < 0.8 THEN 0.8
            WHEN stock_flow_factor_raw > 1.2 THEN 1.2
            ELSE stock_flow_factor_raw
        END AS stock_flow_factor,

        CASE
            WHEN demand_day_level = 'holiday' THEN 0.90
            WHEN demand_day_level = 'peak' THEN 0.85
            ELSE 0.80
        END AS total_lower_factor,

        CASE
            WHEN demand_day_level = 'holiday' THEN 1.40
            WHEN demand_day_level = 'peak' THEN 1.35
            ELSE 1.30
        END AS total_upper_factor,

        CASE
            -- 节假日首日：首日备货可更积极，动态上限允许接近库存流水高峰最大值
            WHEN demand_day_level = 'holiday'
             AND NVL(is_holiday_start, 0) = 1
            THEN GREATEST(
                NVL(high_peak_stock_flow_max_kg, 0) * 1.05,
                NVL(high_peak_stock_flow_median_kg, 0) * 1.50,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.30
            )

            -- 节假日后续日：保持稳健放开，避免被单日库存峰值持续拉高
            WHEN demand_day_level = 'holiday'
            THEN LEAST(
                NVL(high_peak_stock_flow_max_kg, 0) * 1.05,
                GREATEST(
                    NVL(high_peak_stock_flow_median_kg, 0) * 1.50,
                    NVL(high_peak_stock_flow_avg_kg, 0) * 1.30
                )
            )

            -- 高峰日：中位数做稳健锚点，近7天库存流水均值承接近期变化
            WHEN demand_day_level = 'peak'
            THEN GREATEST(
                NVL(high_peak_stock_flow_median_kg, 0) * 1.35,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.15,
                NVL(recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.05
            )

            -- 普通日：以中位数为主，近7天库存流水均值用于识别近期真实变化
            ELSE GREATEST(
                NVL(low_peak_stock_flow_median_kg, 0) * 1.25,
                NVL(recent_7d_low_peak_stock_flow_avg_kg, 0) * 1.3
            )
        END AS hist_dynamic_upper_kg,

        stock_flow_factor_reason
    FROM total_cap_calibration_raw
),
cap_base_raw AS (
    -- 拼接主三个部位
    -- 当前口径：
    -- 1. 先将沽清修正系数 sellout_factor 纳入总量基础值
    -- 2. normal：60% 当前修正预测 + 40% 近7天同峰型库存流水均值
    -- 3. peak：70% 当前修正预测 + 30% 近7天高峰库存流水均值，并增加非对称护栏
    -- 4. holiday：不再乘普通高峰偏差因子，改为 80% 沽清后预测 + 20% 节假日历史锚点，并保护不低于沽清后预测
    -- 5. 中位数/最大值使用近50天稳健锚点；总量校准因子/统计值使用近7天库存流水口径
    SELECT
        m.store_code,
        m.pos_store_id,
        m.biz_date,
        m.rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        NVL(c.material_base_unit_code, '') AS material_base_unit_code,
        m.d_tender_raw_unconstrained_kg,
        m.d_fat_raw_unconstrained_kg,
        m.d_dragon_raw_unconstrained_kg,
        m.other_raw_unconstrained_kg,

        m.forecast_raw_total_kg,
        NVL(c.total_cap_kg, 0) AS total_cap_kg,
        NVL(fc.sellout_factor, 1.0) AS sellout_factor_for_total,
        COALESCE(sf.demand_day_level, 'normal') AS demand_day_level,
        NVL(sf.is_holiday_start, 0) AS is_holiday_start,
        NVL(sf.total_lower_factor, 0.8) AS total_lower_factor,
        NVL(sf.total_upper_factor, 1.2) AS total_upper_factor,
        NVL(sf.hist_dynamic_upper_kg, 0) AS hist_dynamic_upper_kg,

    ROUND(
        CASE
            -- 节假日：不直接使用普通高峰偏差因子，避免节假日被短期因子过度放大或压低
            -- 80% 沽清后预测 + 20% 节假日锚点，并保护不低于 total_cap * sellout_factor
            -- holiday_ref = max(近7天高峰库存流水均值、近50天高峰中位数、近50天高峰最大值)
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'holiday' THEN
                GREATEST(
                    -- 不低于沽清后预测
                    NVL(c.total_cap_kg, 0) * NVL(fc.sellout_factor, 1.0),

                    -- 普通节假日：80% 沽清后预测 + 20% 库存/菜品综合锚点
                    (
                        NVL(c.total_cap_kg, 0)
                        * NVL(fc.sellout_factor, 1.0)
                    ) * 0.8
                    + GREATEST(
                        NVL(sf.stock_flow_stat_ref_kg, 0),
                        NVL(sf.high_peak_stock_flow_median_kg, 0),
                        NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0),
                        NVL(sf.high_peak_stock_flow_max_kg, 0)
                    ) * 0.2,

                    -- 节假日首日 + 大开货量门店：20% 沽清后预测 + 80% 近50天库存流水高峰最大值
                    -- 条件限制：库存高峰最大值 >= 20kg 且沽清后预测 >= 15kg，避免小体量门店被历史极值拉飞
                    CASE
                        WHEN NVL(sf.is_holiday_start, 0) = 1
                         AND NVL(sf.high_peak_stock_flow_max_kg, 0) >= 20
                         AND NVL(c.total_cap_kg, 0) * NVL(fc.sellout_factor, 1.0) >= 15
                        THEN
                            NVL(c.total_cap_kg, 0) * NVL(fc.sellout_factor, 1.0) * 0.2
                            + NVL(sf.high_peak_stock_flow_max_kg, 0) * 0.8
                        ELSE 0
                    END
                )

            -- 没有同峰型历史统计均值时，只使用偏差因子
            WHEN NVL(sf.stock_flow_stat_ref_kg, 0) <= 0 THEN
                NVL(c.total_cap_kg, 0)
                * NVL(fc.sellout_factor, 1.0)
                * NVL(sf.stock_flow_factor, 1.0)
            -- 高峰日：使用 70/30 近7天高峰库存流水均值融合；
            -- 当前阶段只做偏低抬升，不做偏高压低，避免误伤预测长期偏低但高峰承接增强的门店。
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak' THEN
                CASE
                    -- 情况1：factor < 1，说明近7天库存流水相对历史预测偏低；
                    -- 但高峰日不能继续被 factor 压低，给明显偏低门店一个统计下限
                    WHEN NVL(sf.stock_flow_factor_raw, 1.0) < 1.0
                    AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0
                    AND GREATEST(
                            NVL(sf.stock_flow_stat_ref_kg, 0) * 1.10,
                            NVL(sf.high_peak_stock_flow_median_kg, 0) * 1.10
                        )
                        >
                        (
                            (
                                NVL(c.total_cap_kg, 0)
                                * NVL(fc.sellout_factor, 1.0)
                                * NVL(sf.stock_flow_factor, 1.0)
                            ) * 0.7
                            + NVL(sf.stock_flow_stat_ref_kg, 0) * 0.3
                        ) + 2
                    THEN GREATEST(
                        (
                            NVL(c.total_cap_kg, 0)
                            * NVL(fc.sellout_factor, 1.0)
                            * NVL(sf.stock_flow_factor, 1.0)
                        ) * 0.7
                        + NVL(sf.stock_flow_stat_ref_kg, 0) * 0.3,

                        NVL(sf.stock_flow_stat_ref_kg, 0) * 1.05,
                        NVL(sf.high_peak_stock_flow_median_kg, 0) * 1.05
                    )
                    -- 情况2：factor 明显偏高，但只压“70/30超过高峰承接锚点”的门店；
                    WHEN NVL(sf.stock_flow_factor_raw, 1.0) > 1.15
                    AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0

                    -- factor侧结果明显高于近7天统计值，说明存在被factor放大的风险
                    AND (
                            NVL(c.total_cap_kg, 0)
                            * NVL(fc.sellout_factor, 1.0)
                            * NVL(sf.stock_flow_factor, 1.0)
                        ) > NVL(sf.stock_flow_stat_ref_kg, 0) * 1.15

                    -- 当前70/30结果超过历史动态上限一定幅度，才认为被factor拉飞
                    AND (
                            (
                                NVL(c.total_cap_kg, 0)
                                * NVL(fc.sellout_factor, 1.0)
                                * NVL(sf.stock_flow_factor, 1.0)
                            ) * 0.7
                            + NVL(sf.stock_flow_stat_ref_kg, 0) * 0.3
                        )
                        >
                        NVL(sf.hist_dynamic_upper_kg, 0)
                        + GREATEST(
                            1.0,
                            NVL(sf.hist_dynamic_upper_kg, 0) * 0.03
                        )
                    THEN LEAST(
                        (
                            NVL(c.total_cap_kg, 0)
                            * NVL(fc.sellout_factor, 1.0)
                            * NVL(sf.stock_flow_factor, 1.0)
                        ) * 0.7
                        + NVL(sf.stock_flow_stat_ref_kg, 0) * 0.3,

                        -- 压低目标：回到近7天高峰统计值附近，不用hist_dynamic_upper
                        GREATEST(
                            NVL(sf.stock_flow_stat_ref_kg, 0) * 1.05,
                            NVL(sf.high_peak_stock_flow_median_kg, 0) * 1.10
                        )
                    )
                    -- 其他高峰门店保持原 70/30，不做偏高压低
                    ELSE
                        (
                            NVL(c.total_cap_kg, 0)
                            * NVL(fc.sellout_factor, 1.0)
                            * NVL(sf.stock_flow_factor, 1.0)
                        ) * 0.7
                        + NVL(sf.stock_flow_stat_ref_kg, 0) * 0.3
                END
            -- 周三会员日：在普通低峰日公式基础上，整体开货量上浮10%
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'normal'
             AND NVL(sf.week_day, '') IN ('周三', '星期三', 'Wednesday', 'WEDNESDAY', '3')
             AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0 THEN
                (
                    NVL(c.total_cap_kg, 0)
                    * NVL(sf.stock_flow_factor, 1.0)
                    * 0.6 * NVL(fc.sellout_factor, 1.0)
                    + sf.stock_flow_stat_ref_kg * 0.4
                ) * 1.1
            -- 普通日：直接使用 60% 当前修正预测 + 40% 近7天低峰库存流水均值
            ELSE
                (
                    NVL(c.total_cap_kg, 0)
                    * NVL(fc.sellout_factor, 1.0)
                    * NVL(sf.stock_flow_factor, 1.0) * 0.6
                + sf.stock_flow_stat_ref_kg * 0.4
                    ) 
        END
    , 6) AS total_corr_cap_kg_raw

    FROM main_raw m
    JOIN total_cap c
      ON m.pos_store_id = c.pos_store_id
     AND m.biz_date = c.biz_date
    LEFT JOIN forecast_correction_summary fc
      ON m.pos_store_id = fc.pos_store_id
     AND m.biz_date = fc.biz_date
    LEFT JOIN total_cap_calibration sf
      ON m.pos_store_id = sf.pos_store_id
     AND m.biz_date = sf.biz_date
),
cap_base AS (
    -- 最终限幅：按日期类型动态控制;normal：0.80~1.30；peak：0.85~1.35；holiday：0.90~1.40;上限同时参考历史同峰型中位数/均值/近7天趋势，节假日再用历史高峰最大值做保护
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,

        forecast_raw_total_kg,
        total_cap_kg,
        sellout_factor_for_total,
        demand_day_level,
        total_lower_factor,
        total_upper_factor,
        hist_dynamic_upper_kg,

        ROUND(
            CASE
                WHEN total_cap_kg <= 0 THEN 0

                WHEN total_corr_cap_kg_raw < total_cap_kg * NVL(total_lower_factor, 0.8)
                THEN total_cap_kg * NVL(total_lower_factor, 0.8)

                WHEN total_corr_cap_kg_raw >
                     GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.2),
                         NVL(hist_dynamic_upper_kg, 0)
                     )
                THEN GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.2),
                         NVL(hist_dynamic_upper_kg, 0)
                     )

                ELSE total_corr_cap_kg_raw
            END
        , 6) AS total_corr_cap_kg
    FROM cap_base_raw
),
cap_with_other AS (
    -- 优先扣除other
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,

        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,

        CASE
            WHEN total_cap_kg <= 0 THEN 0
            WHEN other_raw_unconstrained_kg <= 0 THEN 1
            WHEN other_raw_unconstrained_kg <= total_cap_kg THEN 1
            ELSE total_cap_kg / other_raw_unconstrained_kg
        END AS other_scale_raw,

        CASE
            WHEN total_corr_cap_kg <= 0 THEN 0
            WHEN other_raw_unconstrained_kg <= 0 THEN 1
            WHEN other_raw_unconstrained_kg <= total_corr_cap_kg THEN 1
            ELSE total_corr_cap_kg / other_raw_unconstrained_kg
        END AS other_scale_corr
    FROM cap_base
),
scheme_seed AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,

        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,

        other_scale_raw,
        other_raw_unconstrained_kg * other_scale_raw AS other_raw_constrained_kg,
        CASE
            WHEN total_cap_kg - other_raw_unconstrained_kg * other_scale_raw > 0
            THEN total_cap_kg - other_raw_unconstrained_kg * other_scale_raw
            ELSE 0
        END AS main_cap_raw_kg,

        other_scale_corr,
        other_raw_unconstrained_kg * other_scale_corr AS other_corr_constrained_kg,
        CASE
            WHEN total_corr_cap_kg - other_raw_unconstrained_kg * other_scale_corr > 0
            THEN total_corr_cap_kg - other_raw_unconstrained_kg * other_scale_corr
            ELSE 0
        END AS main_cap_corr_kg
    FROM cap_with_other
),
three_scheme AS (
    -- 生成三套方案；C方案直接使用 dragon_available，避免对 scheme_seed 再做 NOT EXISTS 反连接
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        'SCHEME_A_TENDER' AS scheme_code,
        '以嫩肉为主' AS scheme_name,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,
        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,
        other_scale_raw,
        other_raw_constrained_kg,
        main_cap_raw_kg,
        CASE
            WHEN tender_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum / 2.0 * d_tender_raw_unconstrained_kg
            ELSE 0
        END AS t_main_raw_unconstrained_kg,
        other_scale_corr,
        other_corr_constrained_kg,
        main_cap_corr_kg,
        CASE
            WHEN tender_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum / 2.0 * d_tender_raw_unconstrained_kg
            ELSE 0
        END AS t_main_corr_unconstrained_kg
    FROM scheme_seed

    UNION ALL

    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        'SCHEME_B_FAT' AS scheme_code,
        '以肥胼为主' AS scheme_name,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,
        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,
        other_scale_raw,
        other_raw_constrained_kg,
        main_cap_raw_kg,
        CASE
            WHEN fat_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum * d_fat_raw_unconstrained_kg
            ELSE 0
        END AS t_main_raw_unconstrained_kg,
        other_scale_corr,
        other_corr_constrained_kg,
        main_cap_corr_kg,
        CASE
            WHEN fat_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum * d_fat_raw_unconstrained_kg
            ELSE 0
        END AS t_main_corr_unconstrained_kg
    FROM scheme_seed

    UNION ALL

    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        tender_available,
        fat_available,
        dragon_available,
        main_part_weight_sum,
        'SCHEME_C_DRAGON' AS scheme_code,
        '以吊龙为主' AS scheme_name,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,
        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,
        other_scale_raw,
        other_raw_constrained_kg,
        main_cap_raw_kg,
        CASE
            WHEN dragon_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum * d_dragon_raw_unconstrained_kg
            ELSE 0
        END AS t_main_raw_unconstrained_kg,
        other_scale_corr,
        other_corr_constrained_kg,
        main_cap_corr_kg,
        CASE
            WHEN dragon_available = 1 AND main_part_weight_sum > 0
            THEN main_part_weight_sum * d_dragon_raw_unconstrained_kg
            ELSE 0
        END AS t_main_corr_unconstrained_kg
    FROM scheme_seed
    WHERE dragon_available = 1
),

scheme_calc AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,
        other_scale_raw,
        other_raw_constrained_kg,
        main_cap_raw_kg,
        t_main_raw_unconstrained_kg,
        t_main_raw_unconstrained_kg
            * CASE WHEN tender_available = 1 AND main_part_weight_sum > 0 THEN 2.0 / main_part_weight_sum ELSE 0 END AS d_tender_raw_211_kg,
        t_main_raw_unconstrained_kg
            * CASE WHEN fat_available = 1 AND main_part_weight_sum > 0 THEN 1.0 / main_part_weight_sum ELSE 0 END AS d_fat_raw_211_kg,
        t_main_raw_unconstrained_kg
            * CASE WHEN dragon_available = 1 AND main_part_weight_sum > 0 THEN 1.0 / main_part_weight_sum ELSE 0 END AS d_dragon_raw_211_kg,
        CASE
            WHEN t_main_raw_unconstrained_kg <= 0 THEN 0
            WHEN t_main_raw_unconstrained_kg <= main_cap_raw_kg THEN 1
            ELSE main_cap_raw_kg / t_main_raw_unconstrained_kg
        END AS main_scale_raw,
        other_scale_corr,
        other_corr_constrained_kg,
        main_cap_corr_kg,
        t_main_corr_unconstrained_kg,
        t_main_corr_unconstrained_kg
            * CASE WHEN tender_available = 1 AND main_part_weight_sum > 0 THEN 2.0 / main_part_weight_sum ELSE 0 END AS d_tender_corr_211_kg,
        t_main_corr_unconstrained_kg
            * CASE WHEN fat_available = 1 AND main_part_weight_sum > 0 THEN 1.0 / main_part_weight_sum ELSE 0 END AS d_fat_corr_211_kg,
        t_main_corr_unconstrained_kg
            * CASE WHEN dragon_available = 1 AND main_part_weight_sum > 0 THEN 1.0 / main_part_weight_sum ELSE 0 END AS d_dragon_corr_211_kg,
        CASE
            WHEN t_main_corr_unconstrained_kg <= 0 THEN 0
            WHEN t_main_corr_unconstrained_kg <= main_cap_corr_kg THEN 1
            ELSE main_cap_corr_kg / t_main_corr_unconstrained_kg
        END AS main_scale_corr,
        CASE WHEN other_scale_corr < 1 THEN 1 ELSE 0 END AS is_other_capped
    FROM three_scheme
),

scheme_constrained_final AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        forecast_raw_total_kg,
        total_cap_kg,
        total_corr_cap_kg,
        material_base_unit_code,
        d_tender_raw_unconstrained_kg,
        d_fat_raw_unconstrained_kg,
        d_dragon_raw_unconstrained_kg,
        other_raw_unconstrained_kg,
        other_scale_raw,
        other_raw_constrained_kg,
        d_tender_raw_211_kg * main_scale_raw AS d_tender_raw_constrained_kg,
        d_fat_raw_211_kg * main_scale_raw AS d_fat_raw_constrained_kg,
        d_dragon_raw_211_kg * main_scale_raw AS d_dragon_raw_constrained_kg,
        t_main_raw_unconstrained_kg * main_scale_raw AS main_total_raw_constrained_kg,
        other_scale_corr,
        other_corr_constrained_kg,
        d_tender_corr_211_kg * main_scale_corr AS d_tender_corr_constrained_kg,
        d_fat_corr_211_kg * main_scale_corr AS d_fat_corr_constrained_kg,
        d_dragon_corr_211_kg * main_scale_corr AS d_dragon_corr_constrained_kg,
        t_main_corr_unconstrained_kg * main_scale_corr AS main_total_corr_constrained_kg,
        d_tender_corr_211_kg * main_scale_corr - d_tender_raw_unconstrained_kg AS scheme_delta_tender_kg,
        d_fat_corr_211_kg * main_scale_corr - d_fat_raw_unconstrained_kg AS scheme_delta_fat_kg,
        d_dragon_corr_211_kg * main_scale_corr - d_dragon_raw_unconstrained_kg AS scheme_delta_dragon_kg,
        CASE WHEN main_scale_corr < 1 THEN 1 ELSE 0 END AS is_main_capped,
        is_other_capped,
        CASE
            WHEN total_corr_cap_kg
                 - (
                     other_corr_constrained_kg
                     + t_main_corr_unconstrained_kg * main_scale_corr
                   ) > 0
            THEN total_corr_cap_kg
                 - (
                     other_corr_constrained_kg
                     + t_main_corr_unconstrained_kg * main_scale_corr
                   )
            ELSE 0
        END AS cap_gap_kg
    FROM scheme_calc
),
--方案展开明细行
main_rows AS (
    SELECT
        s.store_code,
        s.pos_store_id,
        s.biz_date,
        s.rule_version,
        s.scheme_code,
        s.scheme_name,
        s.forecast_raw_total_kg,
        'main' AS part_group,
        '嫩肉' AS part_code,
        s.material_base_unit_code,
        s.d_tender_raw_unconstrained_kg AS raw_unconstrained_kg,
        s.d_tender_raw_constrained_kg AS raw_constrained_kg,
        s.d_tender_corr_constrained_kg AS corr_constrained_kg,
        s.scheme_delta_tender_kg,
        s.scheme_delta_fat_kg,
        s.scheme_delta_dragon_kg,
        s.total_cap_kg,
        s.total_corr_cap_kg,
        s.cap_gap_kg,
        s.is_main_capped,
        s.is_other_capped
    FROM scheme_constrained_final s

    UNION ALL

    SELECT
        s.store_code,
        s.pos_store_id,
        s.biz_date,
        s.rule_version,
        s.scheme_code,
        s.scheme_name,
        s.forecast_raw_total_kg,
        'main' AS part_group,
        '肥胼' AS part_code,
        s.material_base_unit_code,
        s.d_fat_raw_unconstrained_kg AS raw_unconstrained_kg,
        s.d_fat_raw_constrained_kg AS raw_constrained_kg,
        s.d_fat_corr_constrained_kg AS corr_constrained_kg,
        s.scheme_delta_tender_kg,
        s.scheme_delta_fat_kg,
        s.scheme_delta_dragon_kg,
        s.total_cap_kg,
        s.total_corr_cap_kg,
        s.cap_gap_kg,
        s.is_main_capped,
        s.is_other_capped
    FROM scheme_constrained_final s

    UNION ALL

    SELECT
        s.store_code,
        s.pos_store_id,
        s.biz_date,
        s.rule_version,
        s.scheme_code,
        s.scheme_name,
        s.forecast_raw_total_kg,
        'main' AS part_group,
        '吊龙' AS part_code,
        s.material_base_unit_code,
        s.d_dragon_raw_unconstrained_kg AS raw_unconstrained_kg,
        s.d_dragon_raw_constrained_kg AS raw_constrained_kg,
        s.d_dragon_corr_constrained_kg AS corr_constrained_kg,
        s.scheme_delta_tender_kg,
        s.scheme_delta_fat_kg,
        s.scheme_delta_dragon_kg,
        s.total_cap_kg,
        s.total_corr_cap_kg,
        s.cap_gap_kg,
        s.is_main_capped,
        s.is_other_capped
    FROM scheme_constrained_final s
),
other_rows AS (
    SELECT
        s.store_code,
        s.pos_store_id,
        s.biz_date,
        s.rule_version,
        s.scheme_code,
        s.scheme_name,
        s.forecast_raw_total_kg,
        'other' AS part_group,
        o.part_code,
        s.material_base_unit_code,
        o.raw_unconstrained_kg AS raw_unconstrained_kg,
        o.raw_unconstrained_kg * s.other_scale_raw AS raw_constrained_kg,
        o.raw_unconstrained_kg * s.other_scale_corr AS corr_constrained_kg,
        s.scheme_delta_tender_kg,
        s.scheme_delta_fat_kg,
        s.scheme_delta_dragon_kg,
        s.total_cap_kg,
        s.total_corr_cap_kg,
        s.cap_gap_kg,
        s.is_main_capped,
        s.is_other_capped
    FROM scheme_constrained_final s
    JOIN other_part_raw o
      ON s.pos_store_id = o.pos_store_id
     AND s.biz_date = o.biz_date
),
plan_base AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        forecast_raw_total_kg,
        part_group,
        part_code,
        material_base_unit_code,
        raw_unconstrained_kg,
        raw_constrained_kg,
        corr_constrained_kg,
        scheme_delta_tender_kg,
        scheme_delta_fat_kg,
        scheme_delta_dragon_kg,
        total_cap_kg,
        total_corr_cap_kg,
        cap_gap_kg,
        is_main_capped,
        is_other_capped
    FROM main_rows

    UNION ALL

    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        forecast_raw_total_kg,
        part_group,
        part_code,
        material_base_unit_code,
        raw_unconstrained_kg,
        raw_constrained_kg,
        corr_constrained_kg,
        scheme_delta_tender_kg,
        scheme_delta_fat_kg,
        scheme_delta_dragon_kg,
        total_cap_kg,
        total_corr_cap_kg,
        cap_gap_kg,
        is_main_capped,
        is_other_capped
    FROM other_rows
),
plan_with_ratio AS (
    -- 结果合并
    SELECT
        p.store_code,
        p.pos_store_id,
        p.biz_date,
        p.rule_version,
        p.scheme_code,
        p.scheme_name,
        p.part_group,
        p.part_code,
         p.material_base_unit_code,
        p.raw_unconstrained_kg,
        p.raw_constrained_kg,
        p.corr_constrained_kg,
        p.scheme_delta_tender_kg,
        p.scheme_delta_fat_kg,
        p.scheme_delta_dragon_kg,
        p.total_cap_kg,
        p.total_corr_cap_kg,
        p.cap_gap_kg,
        p.is_main_capped,
        p.is_other_capped,
        p.forecast_raw_total_kg,
        fc.sellout_factor,
        fc.sellout_risk_score,
        COALESCE(dp.peak_day_type, '低峰日') AS peak_day_type,
        0.7 AS delivery_ratio_1,
        0.3 AS delivery_ratio_2
       -- COALESCE(r.delivery_ratio_1, 0.5) AS delivery_ratio_1,
       -- 1 - COALESCE(r.delivery_ratio_1, 0.5) AS delivery_ratio_2
    FROM plan_base p
    LEFT JOIN forecast_correction_summary fc
      ON p.pos_store_id = fc.pos_store_id
     AND p.biz_date = fc.biz_date
    LEFT JOIN future_date_profile dp
      ON p.biz_date = dp.biz_date
),
snow_adjust_base AS (
    SELECT
        p.*,

        -- 是否低峰日
        CASE
            WHEN NVL(p.peak_day_type, '') IN ('低峰日', 'low', 'LOW') THEN 1
            ELSE 0
        END AS is_low_peak_day,

        -- 是否高峰日
        CASE
            WHEN NVL(p.peak_day_type, '') IN ('高峰日', 'peak', 'PEAK') THEN 1
            ELSE 0
        END AS is_high_peak_day,

        -- 雪花增加量：高低峰日：雪花固定增加 1kg
        SUM(
            CASE
                WHEN NVL(p.peak_day_type, '') IN ('低峰日', 'low', 'LOW', '高峰日', 'peak', 'PEAK')
                AND p.part_group = 'other'
                AND p.part_code = '雪花'
                THEN 1.0
                ELSE 0
            END
        ) OVER (
            PARTITION BY p.pos_store_id, p.biz_date, p.scheme_code
        ) AS snow_uplift_kg,

        -- 当前主三部位总量，用来等比例扣减
        SUM(
            CASE
                WHEN p.part_group = 'main' THEN p.corr_constrained_kg
                ELSE 0
            END
        ) OVER (
            PARTITION BY p.pos_store_id, p.biz_date, p.scheme_code
        ) AS main_corr_total_before_adjust_kg
    FROM plan_with_ratio p
),
plan_with_ratio_adjusted AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        part_group,
        part_code,
        material_base_unit_code,
        raw_unconstrained_kg,
        raw_constrained_kg,

        CASE
            -- 高低峰日：雪花统一 +1kg
            WHEN (is_low_peak_day = 1 OR is_high_peak_day = 1)
            AND part_group = 'other'
            AND part_code = '雪花'
            THEN corr_constrained_kg + 1

            -- 低峰日/高峰日：主三部位按原占比扣减雪花增加量，保证总量不变
            WHEN (is_low_peak_day = 1 OR is_high_peak_day = 1)
             AND part_group = 'main'
             AND main_corr_total_before_adjust_kg > 0
            THEN GREATEST(
                corr_constrained_kg
                - snow_uplift_kg * corr_constrained_kg / main_corr_total_before_adjust_kg,
                0
            )

            -- other 其他分量不调整
            ELSE corr_constrained_kg
        END AS corr_constrained_kg,

        -- delta 也要跟着最终主部位调整后的量重算
        CASE
            WHEN (is_low_peak_day = 1 OR is_high_peak_day = 1)
             AND part_group = 'main'
             AND part_code = '嫩肉'
             AND main_corr_total_before_adjust_kg > 0
            THEN GREATEST(
                corr_constrained_kg
                - snow_uplift_kg * corr_constrained_kg / main_corr_total_before_adjust_kg,
                0
            ) - raw_unconstrained_kg
            ELSE scheme_delta_tender_kg
        END AS scheme_delta_tender_kg,

        CASE
            WHEN (is_low_peak_day = 1 OR is_high_peak_day = 1)
             AND part_group = 'main'
             AND part_code = '肥胼'
             AND main_corr_total_before_adjust_kg > 0
            THEN GREATEST(
                corr_constrained_kg
                - snow_uplift_kg * corr_constrained_kg / main_corr_total_before_adjust_kg,
                0
            ) - raw_unconstrained_kg
            ELSE scheme_delta_fat_kg
        END AS scheme_delta_fat_kg,

        CASE
            WHEN (is_low_peak_day = 1 OR is_high_peak_day = 1)
             AND part_group = 'main'
             AND part_code = '吊龙'
             AND main_corr_total_before_adjust_kg > 0
            THEN GREATEST(
                corr_constrained_kg
                - snow_uplift_kg * corr_constrained_kg / main_corr_total_before_adjust_kg,
                0
            ) - raw_unconstrained_kg
            ELSE scheme_delta_dragon_kg
        END AS scheme_delta_dragon_kg,

        total_cap_kg,
        total_corr_cap_kg,
        cap_gap_kg,
        is_main_capped,
        is_other_capped,
        forecast_raw_total_kg,
        sellout_factor,
        sellout_risk_score,
        peak_day_type,
        delivery_ratio_1,
        delivery_ratio_2
    FROM snow_adjust_base
),
other_floor_base AS (
    SELECT
        p.*,

        -- other部位小量兜底增加量：0 < corr_constrained_kg < 0.25kg 时，最终要抬到 0.5kg
        CASE
            WHEN p.part_group = 'other'
             AND p.corr_constrained_kg > 0
             AND p.corr_constrained_kg < 0.25
            THEN 0.5 - p.corr_constrained_kg
            ELSE 0
        END AS other_floor_uplift_kg,

        -- 当前方案下 other 兜底总增加量
        SUM(
            CASE
                WHEN p.part_group = 'other'
                 AND p.corr_constrained_kg > 0
                 AND p.corr_constrained_kg < 0.25
                THEN 0.5 - p.corr_constrained_kg
                ELSE 0
            END
        ) OVER (
            PARTITION BY p.pos_store_id, p.biz_date, p.scheme_code
        ) AS other_floor_uplift_total_kg,

        -- 当前方案下主三部位总量，用来按比例扣减
        SUM(
            CASE
                WHEN p.part_group = 'main' THEN p.corr_constrained_kg
                ELSE 0
            END
        ) OVER (
            PARTITION BY p.pos_store_id, p.biz_date, p.scheme_code
        ) AS main_corr_total_before_other_floor_kg
    FROM plan_with_ratio_adjusted p
),
plan_with_ratio_other_floor AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        rule_version,
        scheme_code,
        scheme_name,
        part_group,
        part_code,
        material_base_unit_code,
        raw_unconstrained_kg,
        raw_constrained_kg,

        CASE
            -- other小量抬到0.5kg：前提是主部位有足够量可扣，保证总量严格不变
            WHEN part_group = 'other'
             AND corr_constrained_kg > 0
             AND corr_constrained_kg < 0.25
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN 0.5

            -- 主三部位按当前占比扣减other兜底增加量
            WHEN part_group = 'main'
             AND other_floor_uplift_total_kg > 0
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN corr_constrained_kg
                 - other_floor_uplift_total_kg
                   * corr_constrained_kg
                   / main_corr_total_before_other_floor_kg

            ELSE corr_constrained_kg
        END AS corr_constrained_kg,

        CASE
            WHEN part_group = 'main'
             AND part_code = '嫩肉'
             AND other_floor_uplift_total_kg > 0
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN corr_constrained_kg
                 - other_floor_uplift_total_kg
                   * corr_constrained_kg
                   / main_corr_total_before_other_floor_kg
                 - raw_unconstrained_kg
            ELSE scheme_delta_tender_kg
        END AS scheme_delta_tender_kg,

        CASE
            WHEN part_group = 'main'
             AND part_code = '肥胼'
             AND other_floor_uplift_total_kg > 0
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN corr_constrained_kg
                 - other_floor_uplift_total_kg
                   * corr_constrained_kg
                   / main_corr_total_before_other_floor_kg
                 - raw_unconstrained_kg
            ELSE scheme_delta_fat_kg
        END AS scheme_delta_fat_kg,

        CASE
            WHEN part_group = 'main'
             AND part_code = '吊龙'
             AND other_floor_uplift_total_kg > 0
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN corr_constrained_kg
                 - other_floor_uplift_total_kg
                   * corr_constrained_kg
                   / main_corr_total_before_other_floor_kg
                 - raw_unconstrained_kg
            ELSE scheme_delta_dragon_kg
        END AS scheme_delta_dragon_kg,

        total_cap_kg,
        total_corr_cap_kg,
        cap_gap_kg,

        CASE
            WHEN other_floor_uplift_total_kg > 0
             AND main_corr_total_before_other_floor_kg >= other_floor_uplift_total_kg
            THEN 1
            ELSE is_main_capped
        END AS is_main_capped,

        is_other_capped,
        forecast_raw_total_kg,
        sellout_factor,
        sellout_risk_score,
        peak_day_type,
        delivery_ratio_1,
        delivery_ratio_2
    FROM other_floor_base
),
final_3rows AS (
    -- 最终汇总
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        scheme_code,
        scheme_name,
        MAX(rule_version) AS rule_version,
        MAX(material_base_unit_code) AS material_base_unit_code,
        MAX(peak_day_type) AS peak_day_type,
        MAX(total_cap_kg) AS total_cap_kg,
        MAX(total_corr_cap_kg) AS total_corr_cap_kg,
        MAX(cap_gap_kg) AS scheme_cap_gap_kg,
        MAX(is_main_capped) AS is_main_capped,
        MAX(is_other_capped) AS is_other_capped,

        ROUND(MAX(forecast_raw_total_kg) * 2, 0) / 2 AS forecast_raw_total_kg,

        MAX(ROUND(sellout_factor, 2)) AS sellout_factor,
        MAX(ROUND(sellout_risk_score, 2)) AS sellout_risk_score,

        MAX(CASE WHEN delivery_ratio_1 < 0 THEN 0 WHEN delivery_ratio_1 > 1 THEN 1 ELSE delivery_ratio_1 END) AS delivery_ratio_1,
        MAX(CASE WHEN delivery_ratio_2 < 0 THEN 0 WHEN delivery_ratio_2 > 1 THEN 1 ELSE delivery_ratio_2 END) AS delivery_ratio_2,

        ROUND(
            MAX(
                CASE
                    WHEN part_group = 'main' AND part_code = '嫩肉'
                    THEN corr_constrained_kg - raw_unconstrained_kg
                END
            ) * 2, 0
        ) / 2 AS tender_delta_kg,

        ROUND(
            MAX(
                CASE
                    WHEN part_group = 'main' AND part_code = '肥胼'
                    THEN corr_constrained_kg - raw_unconstrained_kg
                END
            ) * 2, 0
        ) / 2 AS fat_delta_kg,

        ROUND(
            MAX(
                CASE
                    WHEN part_group = 'main' AND part_code = '吊龙'
                    THEN corr_constrained_kg - raw_unconstrained_kg
                END
            ) * 2, 0
        ) / 2 AS dragon_delta_kg,

        CONCAT(
            '{',
            '"嫩肉_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='嫩肉' THEN raw_unconstrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"吊龙_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='吊龙' THEN raw_unconstrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"肥胼_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='肥胼' THEN raw_unconstrained_kg END) * 2, 0)  / 2 AS STRING), '0'),
            CASE
                WHEN SUM(CASE WHEN part_group='other' THEN 1 ELSE 0 END) > 0
                THEN CONCAT(
                    ',',
                    CONCAT_WS(
                        ',',
                        SORT_ARRAY(
                            COLLECT_LIST(
                                CASE
                                    WHEN part_group='other'
                                    THEN CONCAT('"', part_code, '_kg":', CAST(ROUND(raw_unconstrained_kg * 2, 0) / 2 AS STRING))
                                    ELSE NULL
                                END
                            )
                        )
                    )
                )
                ELSE ''
            END,
            '}'
        ) AS part_raw_unconstrained_kg,

        CONCAT(
            '{',
            '"嫩肉_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='嫩肉' THEN raw_constrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"吊龙_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='吊龙' THEN raw_constrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"肥胼_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='肥胼' THEN raw_constrained_kg END) * 2, 0)  / 2 AS STRING), '0'),
            CASE
                WHEN SUM(CASE WHEN part_group='other' THEN 1 ELSE 0 END) > 0
                THEN CONCAT(
                    ',',
                    CONCAT_WS(
                        ',',
                        SORT_ARRAY(
                            COLLECT_LIST(
                                CASE
                                    WHEN part_group='other'
                                    THEN CONCAT('"', part_code, '_kg":', CAST(ROUND(raw_constrained_kg * 2, 0) / 2 AS STRING))
                                    ELSE NULL
                                END
                            )
                        )
                    )
                )
                ELSE ''
            END,
            '}'
        ) AS part_raw_constrained_kg,

        CONCAT(
            '{',
            '"嫩肉_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='嫩肉' THEN corr_constrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"吊龙_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='吊龙' THEN corr_constrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            ',"肥胼_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='肥胼' THEN corr_constrained_kg END) * 2, 0) / 2 AS STRING), '0'),
            CASE
                WHEN SUM(CASE WHEN part_group='other' THEN 1 ELSE 0 END) > 0
                THEN CONCAT(
                    ',',
                    CONCAT_WS(
                        ',',
                        SORT_ARRAY(
                            COLLECT_LIST(
                                CASE
                                    WHEN part_group='other'
                                    THEN CONCAT('"', part_code, '_kg":', CAST(ROUND(corr_constrained_kg * 2, 0) / 2 AS STRING))
                                    ELSE NULL
                                END
                            )
                        )
                    )
                )
                ELSE ''
            END,
            '}'
        ) AS part_corr_constrained_kg,

        CONCAT(
            '{',
            '"嫩肉_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='嫩肉' THEN corr_constrained_kg * delivery_ratio_1 END) * 2, 0) / 2 AS STRING), '0'),
            ',"吊龙_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='吊龙' THEN corr_constrained_kg * delivery_ratio_1 END) * 2, 0) / 2 AS STRING), '0'),
            ',"肥胼_kg":', NVL(CAST(ROUND(MAX(CASE WHEN part_group='main' AND part_code='肥胼' THEN corr_constrained_kg * delivery_ratio_1 END) * 2, 0) / 2 AS STRING), '0'),
            CASE
                WHEN SUM(CASE WHEN part_group='other' THEN 1 ELSE 0 END) > 0
                THEN CONCAT(
                    ',',
                    CONCAT_WS(
                        ',',
                        SORT_ARRAY(
                            COLLECT_LIST(
                                CASE
                                    WHEN part_group='other'
                                    THEN CONCAT('"', part_code, '_kg":', CAST(ROUND((ROUND(corr_constrained_kg * 2, 0) / 2) * delivery_ratio_1 * 2, 0) / 2 AS STRING))
                                    ELSE NULL
                                END
                            )
                        )
                    )
                )
                ELSE ''
            END,
            '}'
        ) AS part_corr_constrained_kg_1,

        CONCAT(
            '{',
            '"嫩肉_kg":',
            CAST(
                (
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='嫩肉'
                                     THEN corr_constrained_kg END), 0) * 2
                    , 0) / 2
                    -
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='嫩肉'
                                     THEN corr_constrained_kg * delivery_ratio_1 END), 0) * 2
                    , 0) / 2
                ) AS STRING
            ),

            ',"吊龙_kg":',
            CAST(
                (
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='吊龙'
                                     THEN corr_constrained_kg END), 0) * 2
                    , 0) / 2
                    -
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='吊龙'
                                     THEN corr_constrained_kg * delivery_ratio_1 END), 0) * 2
                    , 0) / 2
                ) AS STRING
            ),

            ',"肥胼_kg":',
            CAST(
                (
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='肥胼'
                                     THEN corr_constrained_kg END), 0) * 2
                    , 0) / 2
                    -
                    ROUND(
                        NVL(MAX(CASE WHEN part_group='main' AND part_code='肥胼'
                                     THEN corr_constrained_kg * delivery_ratio_1 END), 0) * 2
                    , 0) / 2
                ) AS STRING
            ),

            CASE
                WHEN SUM(CASE WHEN part_group='other' THEN 1 ELSE 0 END) > 0
                THEN CONCAT(
                    ',',
                    CONCAT_WS(
                        ',',
                        SORT_ARRAY(
                            COLLECT_LIST(
                                CASE
                                    WHEN part_group='other'
                                    THEN CONCAT(
                                        '"',
                                        part_code,
                                        '_kg":',
                                        CAST(
                                            (
                                                ROUND(corr_constrained_kg * 2, 0) / 2
                                                -
                                                ROUND((ROUND(corr_constrained_kg * 2, 0) / 2) * delivery_ratio_1 * 2, 0) / 2
                                            ) AS STRING
                                        )
                                    )
                                    ELSE NULL
                                END
                            )
                        )
                    )
                )
                ELSE ''
            END,
            '}'
        ) AS part_corr_constrained_kg_2,
        SUM(
            CASE
                WHEN part_group = 'main'
                THEN ROUND(corr_constrained_kg * 2, 0) / 2
                ELSE 0
            END
        ) AS main_total_kg,

        SUM(
            CASE
                WHEN part_group = 'other'
                THEN ROUND(corr_constrained_kg * 2, 0) / 2
                ELSE 0
            END
        ) AS other_total_kg,

        SUM(ROUND(corr_constrained_kg * 2, 0) / 2) AS total_constrained_kg,

        ABS(
            ROUND(MAX(total_corr_cap_kg) * 2, 0) / 2
            - SUM(ROUND(corr_constrained_kg * 2, 0) / 2)
        ) AS display_cap_gap_kg,

        GETDATE() AS etl_time
    FROM plan_with_ratio_other_floor
    GROUP BY
        store_code,
        pos_store_id,
        biz_date,
        scheme_code,
        scheme_name
),
final_3rows_ranked AS (
    SELECT
        f.*,
        ROW_NUMBER() OVER (
            PARTITION BY f.pos_store_id, f.biz_date
            ORDER BY
                -- 优先选择最终展示口径下，部位合计最贴近修正后总量的方案
                NVL(f.display_cap_gap_kg, 999999) ASC,

                -- gap相同，优先总约束量更大的方案
                ROUND(NVL(f.total_constrained_kg, 0) * 2, 0) / 2 DESC,

                -- 再兜底固定优先级，保证结果稳定
                CASE f.scheme_code
                    WHEN 'SCHEME_A_TENDER' THEN 1
                    WHEN 'SCHEME_B_FAT' THEN 2
                    WHEN 'SCHEME_C_DRAGON' THEN 3
                    ELSE 9
                END ASC
        ) AS scheme_rn
    FROM final_3rows f
)

-- 最终输出公斤数统一按 0.5kg 为最小单位取最近值：ROUND(x * 2, 0) / 2
SELECT
    d.store_code,                                         -- 门店编码
    d.store_name,                                         -- 门店名称
    f.pos_store_id,                                       -- POS门店编码（主键）
    f.biz_date,                                           -- 订货日期
    f.scheme_code,                                        -- 方案编码
    f.scheme_name,                                        -- 方案名（以XX部位为主）
    f.peak_day_type,                                      -- 高/低峰日

    f.forecast_raw_total_kg,                              -- 菜品预测（未做沽清修正）映射成鲜牛肉各部位需求后，再汇总得到的总需求公斤数
    f.part_raw_unconstrained_kg,                          -- 原始预测口径下，各部位未受总量cap约束的全天需求分布（kg）
    f.part_raw_constrained_kg,                            -- 原始预测口径下，各部位受总量cap约束的全天需求分布（kg）
    f.part_corr_constrained_kg,                           -- 按原始部位结构，在修正后总量cap（total_corr_cap_kg）约束下得到的全天分布（kg）
    f.part_corr_constrained_kg_1,                         -- 按原始部位结构，在修正后总量cap约束下得到的第一次配送分布（kg）
    f.part_corr_constrained_kg_2,                         -- 按原始部位结构，在修正后总量cap约束下得到的第二次配送分布（kg）

    f.sellout_risk_score,                                 -- 沽清风险系数[0,1]
    f.sellout_factor,                                     -- 沽清修正倍数[1,1.35]
    f.main_total_kg,                                      -- 最终约束后，主三部位（嫩肉+肥胼+吊龙）的总公斤数
    f.other_total_kg,                                     -- 最终约束后，其他部位的总公斤数
    f.total_constrained_kg,                               -- 最终约束后，全部部位总公斤数
    f.delivery_ratio_1,                                   -- 第一次配送比例
    f.delivery_ratio_2,                                   -- 第二次配送比例
    f.tender_delta_kg,                                    -- 当前方案下，嫩肉最终方案值相对原始需求的偏移量（kg）
    f.fat_delta_kg,                                       -- 当前方案下，肥胼最终方案值相对原始需求的偏移量（kg）
    f.dragon_delta_kg,                                    -- 当前方案下，吊龙最终方案值相对原始需求的偏移量（kg）
    ROUND(f.total_cap_kg * 2, 0) / 2 AS total_cap_kg,     -- 鲜牛肉预测总量（kg）
    ROUND(NVL(f.total_corr_cap_kg, 0) * 2
    , 0) / 2 AS total_corr_cap_kg,                        -- 沽清修正后鲜牛肉预测总量（kg）

    ROUND(
        (
        NVL(f.total_corr_cap_kg, 0)
        *  (
                CASE
                    WHEN f.delivery_ratio_1 < 0 THEN 0
                    WHEN f.delivery_ratio_1 > 1 THEN 1
                    ELSE f.delivery_ratio_1
                END
            )
        ) * 2
    , 0) / 2 AS qty_1_kg,                                           -- 第一次配送总公斤数（按沽清修正总量分配）

    ROUND(NVL(f.total_corr_cap_kg, 0) * 2, 0) / 2
    -
    ROUND(
        (
        NVL(f.total_corr_cap_kg, 0)
        * (
                CASE
                    WHEN f.delivery_ratio_1 < 0 THEN 0
                    WHEN f.delivery_ratio_1 > 1 THEN 1
                    ELSE f.delivery_ratio_1
                END
            )
        ) * 2
    , 0) / 2 AS qty_2_kg,                                           -- 第二次配送总公斤数（按沽清修正总量分配）
    ROUND(f.scheme_cap_gap_kg * 2, 0) / 2 AS scheme_cap_gap_kg,     -- 方案容量剩余kg
    f.is_main_capped,                                               -- 主部位是否触发容量压缩
    f.is_other_capped,                                              -- 其他部位是否触发容量压缩
    f.material_base_unit_code,                                      -- 物料基本单位
    f.etl_time                                                      -- 数据时间
FROM final_3rows_ranked f
LEFT JOIN org_mapping d
  ON f.pos_store_id = d.pos_store_id
JOIN target_store ts
  ON TRIM(d.store_name) = ts.store_name
WHERE f.scheme_rn = 1
;







SELECT
    CAST(store_code AS STRING) AS store_code,
    CAST(pos_store_id AS STRING) AS pos_store_id,
    CAST(dish_unicode AS STRING) AS dish_unicode,
    material_code,
    is_sale,
    is_delete,
    COUNT(1) AS row_cnt
FROM argo_2.dwd_dish_status_df
WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
--   AND CAST(dish_unicode AS STRING) IN ('1019374','1019376','1019394',
--   '1019395','1019396'
--   ) 
  AND CAST(dish_unicode AS STRING) IN ('1018282','1018286','1018302',
  '1018348','1018285','1018283','1018303','1018347'
  ) 
  AND material_code IN ('4023815', '4061244')
GROUP BY
    CAST(store_code AS STRING),
    CAST(pos_store_id AS STRING),
    CAST(dish_unicode AS STRING),
    material_code,
    is_sale,
    is_delete
ORDER BY store_code, material_code;



WITH beef_dish_part_map_rule AS (
    SELECT
        t.store_code,
        t.dish_code,
        t.dish_unicode_list,
        t.dish_name,
        t.part_class,
        t.part_code,
        t.effective_start_date,
        t.effective_end_date,
        t.is_active,
        t.rule_version
    FROM (
        -- explicit：明确主部位-吊龙
        SELECT '*','90004294','1008702,1009059,1014720','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006679','1013987','甄选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008544','1018282','平凉红牛·鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        -- explicit：明确主部位-嫩肉
        UNION ALL SELECT '*','90006681','1013989','鲜切牛嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007441','1015846','超满足鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008547','1018286','平凉红牛·鲜切牛嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004633','1010175','乐享九宫格一人餐','substitute','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005520','1011691','一米长盘盛宴鲜切嫩牛肉','substitute','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004292','1008700,1009061,1014724,1020016','优选鲜切嫩牛肉','substitute','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005794','1012342','优选鲜切嫩牛肉(活动专用)','substitute','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005971','1012659','优选鲜切嫩牛肉(赠送)','substitute','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- explicit：明确主部位-肥胼
        UNION ALL SELECT '*','90004293','1008701,1009060,1014722','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006680','1013988','鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008549','1018302','平凉红牛·鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 三拼：拆成吊龙、肥胼、嫩肉
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 四拼：拆成吊龙、肥胼、嫩肉、匙肉
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-雪花
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008577','1018348','平凉红牛·鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-匙柄
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008546','1018285','平凉红牛·鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-匙肉
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008545','1018283','平凉红牛·鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-花趾
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008550','1018303','平凉红牛·鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-胸口
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','70001216','1003376,1003377,78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008576','1018347','平凉红牛·鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        -- substitute：可替代主部位，后续仍按主部位2:1:1逻辑分摊
        UNION ALL SELECT '*','90005543','1011742','嫩牛+骨头锅','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90009004','1019046,1020017','鲜切牛肉萌趣儿童餐','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007557','1016166','铁板牛肉蛋炒饭','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008487','1018089','茉莉木姜鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004669','1010274,1014363,1014370,1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90002013','1004214,1014220,1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004507','1009322','臻选鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007804','1016634','一米长盘鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008483','1018060','薄荷鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008488','1018090','百香果鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008442','1017954','罗勒鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008404','1017877','一米长盘鲜牛肉(原价)','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008953','1018985','鲜黄牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 门店特例：北京十一店孜然/沙姜使用匙柄
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode_list,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),
org_mapping AS (
    -- 跟羊肉一致：门店编码映射，并给 BOM 区域匹配提供 city_id
    SELECT
        CAST(store_code AS STRING) AS store_code,
        CAST(store_old_code AS STRING) AS store_old_code,
        CAST(pos_store_id AS STRING) AS pos_store_id,
        store_name,
        customer_code,
        CAST(NVL(city_code, 1) AS STRING) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
),

-- 1. 展开手工部位规则
beef_dish_part_rule_base AS (
    SELECT
        t.store_code AS rule_store_code,
        t.dish_code,
        TRIM(u.dish_unicode) AS dish_unicode,
        t.dish_name,
        t.part_class,
        t.part_code,
        t.effective_start_date,
        t.effective_end_date,
        t.is_active,
        t.rule_version
    FROM beef_dish_part_map_rule t
    LATERAL VIEW EXPLODE(SPLIT(t.dish_unicode_list, ',')) u AS dish_unicode
    WHERE TRIM(u.dish_unicode) <> ''
      AND t.is_active = 1
      AND '${bizdate}' BETWEEN t.effective_start_date AND t.effective_end_date
),

-- 1.1 门店级规则与通用规则拆分，避免通用规则 join 后再过滤
beef_dish_part_rule_store AS (
    SELECT
        rule_store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    FROM beef_dish_part_rule_base
    WHERE rule_store_code <> '*'
),

beef_dish_part_rule_common AS (
    SELECT
        rule_store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    FROM beef_dish_part_rule_base
    WHERE rule_store_code = '*'
),

beef_target_material AS (
    -- 鲜切牛肉相关 BOM 物料
    SELECT '1000538' AS material_code
    UNION ALL SELECT '1013438'
    UNION ALL SELECT '4023815'
    UNION ALL SELECT '4061244'
),

beef_rule_dish AS (
    -- 手工规则涉及的目标菜品范围
    SELECT DISTINCT
        dish_code,
        dish_unicode
    FROM beef_dish_part_rule_base
),

beef_store_dish_status AS (
    -- 跟羊肉一致：门店菜品在售状态只用 pos_store_id + dish_unicode
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode
    FROM (
        SELECT
            CAST(store_code AS STRING) AS store_code,
            CAST(pos_store_id AS STRING) AS pos_store_id,
            CAST(dish_unicode AS STRING) AS dish_unicode,
            ROW_NUMBER() OVER (
                PARTITION BY
                    CAST(pos_store_id AS STRING),
                    CAST(dish_unicode AS STRING)
                ORDER BY ds DESC
            ) AS rn,
            is_sale,
            is_delete
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND material_code IN (SELECT material_code FROM beef_target_material)
          AND pos_store_id IS NOT NULL
          AND dish_unicode IS NOT NULL
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
),

beef_store_dish_scope AS (
    -- 用真实门店-菜品在售范围驱动，只按 dish_unicode 命中手工规则
    -- dish_code 从 beef_dish_part_rule_base 中带出
    SELECT DISTINCT
        NVL(m.store_code, s.store_code) AS store_code,
        m.store_old_code,
        NVL(m.store_name, '') AS store_name,
        s.pos_store_id,
        m.customer_code,
        m.city_id,

        r.dish_code,
        s.dish_unicode
    FROM beef_store_dish_status s
    JOIN beef_rule_dish r
      ON s.dish_unicode = r.dish_unicode
    LEFT JOIN org_mapping m
      ON s.pos_store_id = m.pos_store_id
),

store_override_key AS (
    -- 哪些门店-菜品-unicode 存在门店级规则
    SELECT DISTINCT
        s.store_code,
        s.pos_store_id,
        r.dish_code,
        r.dish_unicode
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_store r
      ON s.store_code = r.rule_store_code
     AND s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode
),

target_rule_store AS (
    -- 门店级规则：真实等值 JOIN
    SELECT
        s.store_code,
        s.store_old_code,
        s.store_name,
        s.pos_store_id,
        s.customer_code,
        s.city_id,

        r.rule_store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_store r
      ON s.store_code = r.rule_store_code
     AND s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode

    UNION ALL

    -- 通用规则：只在不存在门店级 override 时使用
    -- 基于真实门店-菜品在售范围，不做 OR JOIN / 常量 JOIN / CROSS JOIN / MAPJOIN
    SELECT
        s.store_code,
        s.store_old_code,
        s.store_name,
        s.pos_store_id,
        s.customer_code,
        s.city_id,

        r.rule_store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_common r
      ON s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode
    LEFT JOIN store_override_key o
      ON s.store_code = o.store_code
     AND s.pos_store_id = o.pos_store_id
     AND s.dish_code = o.dish_code
     AND s.dish_unicode = o.dish_unicode
    WHERE o.pos_store_id IS NULL
),

rule_active_part_base AS (
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version,

        COUNT(1) OVER (
            PARTITION BY
                store_code,
                pos_store_id,
                dish_code,
                dish_unicode
        ) AS part_row_cnt
    FROM target_rule_store
),

-- 3. 三拼/四拼黄卡部位克重
beef_part_weight_override_rule AS (
    SELECT
        dish_code,
        dish_unicode,
        part_code,
        CAST(part_gram_per_serving AS DOUBLE) AS part_gram_per_serving,
        rule_remark
    FROM (
        SELECT '90001875','1003931','吊龙',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','肥胼',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','嫩肉',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','匙肉',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'

        UNION ALL SELECT '90004338','1008820','吊龙',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1008820','肥胼',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1008820','嫩肉',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','吊龙',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','肥胼',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','嫩肉',70,'畅享鲜切牛三拼'

        UNION ALL SELECT '90004875','1010714','吊龙',50,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1010714','肥胼',50,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1010714','嫩肉',50,'臻选鲜切牛三拼'

        UNION ALL SELECT '90004875','1014714','吊龙',70,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1014714','肥胼',70,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1014714','嫩肉',70,'臻选鲜切牛三拼'

        UNION ALL SELECT '90005387','1011472','吊龙',55,'尊萃鲜切牛三拼'
        UNION ALL SELECT '90005387','1011472','肥胼',55,'尊萃鲜切牛三拼'
        UNION ALL SELECT '90005387','1011472','嫩肉',100,'尊萃鲜切牛三拼'

        UNION ALL SELECT '90005932','1012564','吊龙',50,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','肥胼',50,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','嫩肉',100,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','花趾',50,'一米长盘盛宴鲜切牛四拼'

        UNION ALL SELECT '90006841','1014271','吊龙',50,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','肥胼',50,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','嫩肉',100,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','花趾',50,'鲜切牛四拼/云南黄牛·牛四拼'
    ) t(
        dish_code,
        dish_unicode,
        part_code,
        part_gram_per_serving,
        rule_remark
    )
),

-- 4. 按羊肉逻辑取有效 BOM 区域规则
beef_bom_area_base AS (
    SELECT
        area_code,
        area_name,
        bom_relate_id,
        dish_code,
        area_type,
        bom_type,
        bom_sort
    FROM udi.src_aidish_pro_bom_area_df
    WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
      AND change_status = '1'
      AND channel_code IN ('SFWM', 'POS', '315')
      AND dr = 'N'
      AND dish_code IN (
          SELECT DISTINCT dish_code
          FROM beef_dish_part_rule_base
      )
),

beef_bom_hit_candidate AS (
    -- 门店级 BOM：area_type = 3，使用 dish_code + pos_store_id 匹配
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_area_base a
      ON r.dish_code = a.dish_code
     AND r.pos_store_id = a.area_code
    WHERE a.area_type = 3

    UNION ALL

    -- 城市级 BOM：area_type = 2，使用 dish_code + city_id 匹配
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_area_base a
      ON r.dish_code = a.dish_code
     AND r.city_id = a.area_code
    WHERE a.area_type = 2

    UNION ALL

    -- 全国级 BOM：area_type = 1，仅使用 dish_code 匹配
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_area_base a
      ON r.dish_code = a.dish_code
    WHERE a.area_type = 1
),

beef_bom_hit_final AS (
    -- 同一门店菜品如果同时命中门店级/城市级/全国级，优先取 area_type 最大
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_type,
        bom_sort
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    pos_store_id,
                    dish_code,
                    dish_unicode
                ORDER BY
                    area_type DESC,
                    bom_sort DESC,
                    bom_relate_id DESC
            ) AS rn
        FROM beef_bom_hit_candidate
    ) t
    WHERE rn = 1
),

-- 5. 从命中的 bom_relate_id 中取牛肉 BOM 明细
beef_bom_material_raw AS (
    SELECT
        f.store_code,
        f.store_old_code,
        f.store_name,
        f.pos_store_id,
        f.customer_code,
        f.city_id,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        f.bom_relate_id,
        f.area_code,
        f.area_name,
        f.area_type,
        f.bom_type,
        f.bom_sort,

        CAST(bm.material_code AS STRING) AS material_code,
        bm.material_name_b AS material_name,
        CASE
            WHEN CAST(bm.stock_usage AS DOUBLE) > 0
             AND CAST(bm.stock_usage AS DOUBLE) < 10
            THEN CAST(bm.stock_usage AS DOUBLE)

            WHEN CAST(bm.stock_usage AS DOUBLE) >= 10
            THEN CAST(bm.stock_usage AS DOUBLE) / 1000.0

            ELSE NULL
        END AS serving_weight_kg,
        CAST(bm.stock_usage AS DOUBLE) AS stock_usage_raw
    FROM beef_bom_hit_final f
    JOIN udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
      ON f.bom_relate_id = bm.bom_relate_id_b
    WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND bm.material_code IN ('1000538', '1013438', '4023815', '4061244')
      AND CAST(bm.stock_usage AS DOUBLE) > 0
),

beef_bom_material_one AS (
    -- 同一个命中 BOM 内，同一物料如果多条，按羊肉逻辑取 stock_usage 最大
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_type,
        bom_sort,
        material_code,
        material_name,
        serving_weight_kg,
        stock_usage_raw
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    pos_store_id,
                    dish_code,
                    dish_unicode,
                    material_code
                ORDER BY
                    serving_weight_kg DESC,
                    area_type DESC,
                    bom_sort DESC,
                    bom_relate_id DESC
            ) AS rn
        FROM beef_bom_material_raw
        WHERE serving_weight_kg > 0
    ) t
    WHERE rn = 1
),

-- 6. 替换组：1000538 / 1013438 二选一
beef_replace_material_ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                pos_store_id,
                dish_code,
                dish_unicode
            ORDER BY
                CASE
                    WHEN material_code = '1000538' THEN 1
                    WHEN material_code = '1013438' THEN 2
                    ELSE 9
                END ASC,
                serving_weight_kg DESC,
                bom_sort DESC,
                bom_relate_id DESC
        ) AS replace_rn
    FROM beef_bom_material_one
    WHERE material_code IN ('1000538', '1013438')
),

beef_replace_one AS (
    SELECT
        store_code,
        store_name,
        pos_store_id,
        dish_code,
        dish_unicode,
        material_code AS replace_material_code,
        material_name AS replace_material_name,
        serving_weight_kg AS replace_beef_kg_per_serving,
        serving_weight_kg * 1000 AS replace_beef_g_per_serving,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_sort
    FROM beef_replace_material_ranked
    WHERE replace_rn = 1
),

beef_replace_detail AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,
        COUNT(DISTINCT material_code) AS replace_material_cnt,
        CONCAT_WS(',', SORT_ARRAY(COLLECT_LIST(material_code))) AS replace_material_code_list,
        SUM(serving_weight_kg * 1000) AS replace_material_sum_g,
        CONCAT_WS(
            ';',
            SORT_ARRAY(
                COLLECT_LIST(
                    CONCAT(
                        material_code,
                        ':',
                        CAST(ROUND(serving_weight_kg * 1000, 6) AS STRING),
                        'g'
                    )
                )
            )
        ) AS replace_material_detail
    FROM (
        SELECT DISTINCT
            store_code,
            pos_store_id,
            dish_code,
            dish_unicode,
            material_code,
            serving_weight_kg
        FROM beef_bom_material_one
        WHERE material_code IN ('1000538', '1013438')
    ) x
    GROUP BY
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
),

-- 7. 其他牛肉物料：4023815 / 4061244 累加
-- 本版补充 bom_relate_id / area_code / area_name / area_type / bom_sort，避免 only other 物料时 BOM 区域信息丢失
beef_other_material_agg AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,

        MAX(bom_relate_id) AS bom_relate_id,
        MAX(area_code) AS area_code,
        MAX(area_name) AS area_name,
        MAX(area_type) AS area_type,
        MAX(bom_sort) AS bom_sort,

        SUM(serving_weight_kg) AS other_beef_kg_per_serving,
        SUM(serving_weight_kg * 1000) AS other_beef_g_per_serving,
        COUNT(DISTINCT material_code) AS other_beef_material_cnt,
        CONCAT_WS(',', SORT_ARRAY(COLLECT_LIST(material_code))) AS other_beef_material_code_list,
        CONCAT_WS(
            ';',
            SORT_ARRAY(
                COLLECT_LIST(
                    CONCAT(
                        material_code,
                        ':',
                        CAST(ROUND(serving_weight_kg * 1000, 6) AS STRING),
                        'g'
                    )
                )
            )
        ) AS other_beef_material_detail
    FROM (
        SELECT DISTINCT
            store_code,
            pos_store_id,
            dish_code,
            dish_unicode,
            bom_relate_id,
            area_code,
            area_name,
            area_type,
            bom_sort,
            material_code,
            serving_weight_kg
        FROM beef_bom_material_one
        WHERE material_code IN ('4023815', '4061244')
    ) x
    GROUP BY
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
),

-- 8. 汇总整份菜品牛肉 BOM 重量
beef_bom_total AS (
    SELECT
        COALESCE(r.store_code, o.store_code) AS store_code,
        COALESCE(r.pos_store_id, o.pos_store_id) AS pos_store_id,
        COALESCE(r.dish_code, o.dish_code) AS dish_code,
        COALESCE(r.dish_unicode, o.dish_unicode) AS dish_unicode,

        r.replace_material_code,
        r.replace_material_name,
        r.replace_beef_kg_per_serving,
        r.replace_beef_g_per_serving,

        rd.replace_material_cnt,
        rd.replace_material_code_list,
        rd.replace_material_sum_g,
        rd.replace_material_detail,

        o.other_beef_kg_per_serving,
        o.other_beef_g_per_serving,
        o.other_beef_material_cnt,
        o.other_beef_material_code_list,
        o.other_beef_material_detail,

        NVL(r.replace_beef_kg_per_serving, 0)
            + NVL(o.other_beef_kg_per_serving, 0) AS total_beef_kg_per_serving,

        NVL(r.replace_beef_g_per_serving, 0)
            + NVL(o.other_beef_g_per_serving, 0) AS total_beef_g_per_serving,

        COALESCE(r.bom_relate_id, o.bom_relate_id) AS bom_relate_id,
        COALESCE(r.area_code, o.area_code) AS area_code,
        COALESCE(r.area_name, o.area_name) AS area_name,
        COALESCE(r.area_type, o.area_type) AS area_type,
        COALESCE(r.bom_sort, o.bom_sort) AS bom_sort,

        CASE
            WHEN r.dish_unicode IS NOT NULL AND o.dish_unicode IS NOT NULL THEN '替换组+其他牛肉物料'
            WHEN r.dish_unicode IS NOT NULL AND o.dish_unicode IS NULL THEN '仅替换组'
            WHEN r.dish_unicode IS NULL AND o.dish_unicode IS NOT NULL THEN '仅其他牛肉物料'
            ELSE '无牛肉BOM'
        END AS bom_beef_source_type
    FROM beef_replace_one r
    LEFT JOIN beef_replace_detail rd
      ON r.store_code = rd.store_code
     AND r.pos_store_id = rd.pos_store_id
     AND r.dish_code = rd.dish_code
     AND r.dish_unicode = rd.dish_unicode
    FULL OUTER JOIN beef_other_material_agg o
      ON r.store_code = o.store_code
     AND r.pos_store_id = o.pos_store_id
     AND r.dish_code = o.dish_code
     AND r.dish_unicode = o.dish_unicode
),

-- 9. 最终区域/门店/菜品/部位规则
beef_dish_part_rule AS (
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,

        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.part_row_cnt,

        o.part_gram_per_serving AS override_part_gram_per_serving,
        o.rule_remark AS override_rule_remark,

        b.bom_relate_id,
        b.area_code AS bom_area_code,
        b.area_name AS bom_area_name,
        b.area_type AS bom_area_type,
        b.bom_sort,

        CASE
            WHEN b.area_type = 3 THEN '门店级BOM'
            WHEN b.area_type = 2 THEN '城市级BOM'
            WHEN b.area_type = 1 THEN '全国级BOM'
            WHEN b.area_type IS NULL THEN '未命中BOM'
            ELSE '其他BOM'
        END AS bom_area_level,

        b.replace_material_code,
        b.replace_material_name,
        b.replace_beef_g_per_serving,
        b.replace_beef_kg_per_serving,
        b.replace_material_cnt,
        b.replace_material_code_list,
        b.replace_material_sum_g,
        b.replace_material_detail,

        b.other_beef_g_per_serving,
        b.other_beef_kg_per_serving,
        b.other_beef_material_cnt,
        b.other_beef_material_code_list,
        b.other_beef_material_detail,

        b.total_beef_g_per_serving,
        b.total_beef_kg_per_serving,
        b.bom_beef_source_type,

        CASE
            WHEN o.part_gram_per_serving IS NOT NULL
                THEN o.part_gram_per_serving
            WHEN r.part_row_cnt = 1
                THEN b.total_beef_g_per_serving
            ELSE NULL
        END AS beef_gram_per_serving,

        CASE
            WHEN o.part_gram_per_serving IS NOT NULL
                THEN 'yellow_card_part_override'
            WHEN b.dish_unicode IS NULL
                THEN 'missing_bom_weight'
            WHEN r.part_row_cnt = 1
                THEN 'bom_single_part_weight_by_bom_area'
            WHEN r.part_row_cnt > 1
                THEN 'multi_part_need_yellow_card'
            ELSE 'unknown'
        END AS weight_source,

        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version,
        GETDATE() AS etl_time
    FROM rule_active_part_base r
    LEFT JOIN beef_bom_total b
      ON r.store_code = b.store_code
     AND r.pos_store_id = b.pos_store_id
     AND r.dish_code = b.dish_code
     AND r.dish_unicode = b.dish_unicode
    LEFT JOIN beef_part_weight_override_rule o
      ON r.dish_code = o.dish_code
     AND r.dish_unicode = o.dish_unicode
     AND r.part_code = o.part_code
)


SELECT
    c.dish_code,
    c.dish_unicode,
    c.dish_name,
    c.store_code,
    c.store_name,
    c.pos_store_id,
    c.city_id,

    c.area_type,
    c.area_name,
    c.bom_relate_id,

    CAST(bm.material_code AS STRING) AS material_code,
    bm.material_name_b AS material_name,
    bm.stock_usage
FROM beef_bom_hit_candidate c
JOIN udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
  ON c.bom_relate_id = bm.bom_relate_id_b
WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
  AND CAST(bm.material_code AS STRING) IN ('4023815', '4061244')
  AND CAST(bm.stock_usage AS DOUBLE) > 0
ORDER BY
    c.dish_code,
    c.dish_unicode,
    c.store_code,
    c.area_type DESC,
    c.area_name;


SELECT
    f.dish_code,
    f.dish_unicode,
    f.dish_name,
    f.store_code,
    f.store_name,
    f.pos_store_id,
    f.city_id,
    f.area_type AS bom_area_type,
    f.area_name AS bom_area_name,
    f.bom_relate_id,

    CAST(bm.material_code AS STRING) AS material_code,
    bm.material_name_b AS material_name,
    bm.stock_usage,
    CASE
        WHEN CAST(bm.stock_usage AS DOUBLE) > 0
         AND CAST(bm.stock_usage AS DOUBLE) < 10
        THEN CAST(bm.stock_usage AS DOUBLE) * 1000
        WHEN CAST(bm.stock_usage AS DOUBLE) >= 10
        THEN CAST(bm.stock_usage AS DOUBLE)
        ELSE NULL
    END AS stock_usage_g
FROM beef_bom_hit_final f
JOIN udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
  ON f.bom_relate_id = bm.bom_relate_id_b
WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
  AND CAST(bm.material_code AS STRING) IN ('4023815', '4061244')
  AND CAST(bm.stock_usage AS DOUBLE) > 0
ORDER BY
    f.dish_code,
    f.dish_unicode,
    f.area_type DESC,
    f.store_code,
    material_code;

SELECT
    dish_code,
    dish_unicode,
    dish_name,
    --bom_area_type,
    --bom_area_name,
    bom_relate_id,
    MAX(CASE WHEN material_code = '1000538' THEN serving_weight_kg * 1000 END) AS g_1000538,
    MAX(CASE WHEN material_code = '1013438' THEN serving_weight_kg * 1000 END) AS g_1013438,
    COUNT(DISTINCT material_code) AS material_cnt
FROM beef_bom_material_one
WHERE material_code IN ('1000538', '1013438')
GROUP BY
    dish_code,
    dish_unicode,
    dish_name,
    --bom_area_type,
    --bom_area_name,
    bom_relate_id
HAVING COUNT(DISTINCT material_code) > 1
ORDER BY
    dish_code,
    dish_unicode
    --bom_area_type DESC,
    --bom_area_name
    ;

-- SELECT
--     dish_code,
--     dish_unicode,
--     dish_name,
--     bom_area_type,
--     bom_area_name,
--     total_beef_g_per_serving,
--     COUNT(DISTINCT store_code) AS store_cnt
-- FROM beef_dish_part_rule
-- WHERE dish_code IN ('90004495', '90004499', '90004496', '90004500')
-- GROUP BY
--     dish_code,
--     dish_unicode,
--     dish_name,
--     bom_area_type,
--     bom_area_name,
--     total_beef_g_per_serving
-- ORDER BY
--     dish_code,
--     total_beef_g_per_serving,
--     bom_area_type DESC;

-- SELECT
--     material_code,
--     COUNT(1) AS row_cnt,
--     COUNT(DISTINCT bom_relate_id) AS bom_cnt,
--     COUNT(DISTINCT dish_unicode) AS dish_cnt
-- FROM beef_bom_material_one
-- GROUP BY material_code
-- ORDER BY material_code;

-- SELECT
--     store_code,
--     store_old_code,
--     store_name,
--     pos_store_id,
--     customer_code,
--     city_id,

--     dish_code,
--     dish_unicode,
--     dish_name,
--     part_class,
--     part_code,
--     part_row_cnt,

--     bom_area_type,
--     bom_area_level,
--     bom_area_code,
--     bom_area_name,
--     bom_relate_id,
--     bom_sort,

--     override_part_gram_per_serving,
--     override_rule_remark,

--     total_beef_g_per_serving,
--     total_beef_kg_per_serving,
--     bom_beef_source_type,

--     beef_gram_per_serving,
--     weight_source,

--     replace_material_code,
--     replace_material_name,
--     replace_beef_g_per_serving,
--     replace_material_cnt,
--     replace_material_code_list,
--     replace_material_detail,

--     other_beef_g_per_serving,
--     other_beef_material_cnt,
--     other_beef_material_code_list,
--     other_beef_material_detail,

--     rule_version,
--     etl_time
-- FROM beef_dish_part_rule
-- ORDER BY
--     city_id,
--     store_code,
--     dish_code,
--     dish_unicode,
--     CASE
--         WHEN part_code = '嫩肉' THEN 1
--         WHEN part_code = '肥胼' THEN 2
--         WHEN part_code = '吊龙' THEN 3
--         WHEN part_code = '匙肉' THEN 4
--         WHEN part_code = '匙柄' THEN 5
--         WHEN part_code = '花趾' THEN 6
--         WHEN part_code = '雪花' THEN 7
--         WHEN part_code = '胸口' THEN 8
--         WHEN part_code = '可替代主部位' THEN 9
--         ELSE 99
--     END
-- ;


WITH target_dish_code AS (
    SELECT '90009004' AS dish_code, '鲜切牛肉萌趣儿童餐' AS dish_name
    UNION ALL SELECT '90004633', '乐享九宫格一人餐'
    UNION ALL SELECT '90004495', '臻选鲜切牛雪花'
    UNION ALL SELECT '90004499', '臻选鲜切牛匙柄'
    UNION ALL SELECT '90004496', '臻选鲜切牛花趾'
    UNION ALL SELECT '90004500', '臻选鲜切牛匙肉'
    UNION ALL SELECT '90004497', '臻选鲜切胸口朥'
    UNION ALL SELECT '90004293', '臻选鲜切牛肥胼'
    UNION ALL SELECT '90007856', '窝蛋鲜牛肉'
    UNION ALL SELECT '90004292', '优选鲜切嫩牛肉'
    UNION ALL SELECT '90004294', '精选鲜切牛吊龙'
    UNION ALL SELECT '90008060', '木姜子鲜牛肉'
    UNION ALL SELECT '90007424', '沙姜鲜切牛肉'
    UNION ALL SELECT '90007409', '孜然鲜切牛肉'
    UNION ALL SELECT '90004338', '畅享鲜切牛三拼'
    UNION ALL SELECT '90007557', '铁板牛肉蛋炒饭'
    UNION ALL SELECT '90008487', '茉莉木姜鲜牛肉'
    UNION ALL SELECT '90006680', '鲜切牛肥胼'
    UNION ALL SELECT '90006681', '鲜切牛嫩肉'
    UNION ALL SELECT '90005520', '一米长盘盛宴鲜切嫩牛肉'
    UNION ALL SELECT '90006679', '甄选鲜切牛吊龙'
    UNION ALL SELECT '90006841', '鲜切牛四拼'
    UNION ALL SELECT '90001871', '鲜切嫩肉'
    UNION ALL SELECT '90001872', '鲜切肥胼'
    UNION ALL SELECT '90001873', '精选鲜切牛雪花'
    UNION ALL SELECT '90001874', '鲜切牛花趾'
    UNION ALL SELECT '90004669', '烤鲜牛肉串'
    UNION ALL SELECT '90002013', '鲜牛肉丸'
    UNION ALL SELECT '90002014', '鲜牛筋丸'
    UNION ALL SELECT '90005794', '优选鲜切嫩牛肉(活动专用)'
    UNION ALL SELECT '90007851', '鲜切肥牛'
    UNION ALL SELECT '90004507', '臻选鲜牛肉丸'
    UNION ALL SELECT '90004875', '臻选鲜切牛三拼'
    UNION ALL SELECT '90007804', '一米长盘鲜牛肉'
    UNION ALL SELECT '90005932', '一米长盘·牛四拼'
    UNION ALL SELECT '90001870', '鲜切匙柄'
    UNION ALL SELECT '90001875', '一次吃全牛肉拼盘'
    UNION ALL SELECT '90001866', '鲜切吊龙'
    UNION ALL SELECT '90001868', '鲜切匙肉'
    UNION ALL SELECT '90008483', '薄荷鲜牛肉'
    UNION ALL SELECT '90008488', '百香果鲜牛肉'
    UNION ALL SELECT '70001216', '鲜切胸口朥'
    UNION ALL SELECT '90008018', '双椒鲜牛肉'
    UNION ALL SELECT '90008442', '罗勒鲜切牛肉'
    UNION ALL SELECT '90007441', '超满足鲜切嫩肉'
    UNION ALL SELECT '90005387', '尊萃鲜切牛三拼'
    UNION ALL SELECT '90008404', '一米长盘鲜牛肉(原价)'
    UNION ALL SELECT '90008544', '平凉红牛·鲜切牛吊龙'
    UNION ALL SELECT '90008545', '平凉红牛·鲜切牛匙肉'
    UNION ALL SELECT '90008953', '鲜黄牛肉'
    UNION ALL SELECT '90008546', '平凉红牛·鲜切牛匙柄'
    UNION ALL SELECT '90008547', '平凉红牛·鲜切牛嫩肉'
    UNION ALL SELECT '90008550', '平凉红牛·鲜切牛花趾'
    UNION ALL SELECT '90008549', '平凉红牛·鲜切牛肥胼'
    UNION ALL SELECT '90008576', '平凉红牛·鲜切胸口朥'
    UNION ALL SELECT '90008577', '平凉红牛·鲜切牛雪花'
    UNION ALL SELECT '90005971', '优选鲜切嫩牛肉(赠送)'
    UNION ALL SELECT '90005543', '嫩牛+骨头锅'
),

dish_dim_all AS (
    SELECT
        dish_code,
        dish_unicode,
        MAX(dish_name) AS dim_dish_name,
        MAX(ds) AS latest_ds,
        COUNT(DISTINCT ds) AS ds_cnt
    FROM cmdm.dim_itm_dish
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
      AND dish_code IN (
          SELECT dish_code FROM target_dish_code
      )
      AND dish_unicode IS NOT NULL
    GROUP BY
        dish_code,
        dish_unicode
),

dish_code_summary AS (
    SELECT
        dish_code,
        COUNT(DISTINCT dish_unicode) AS dish_unicode_cnt
    FROM dish_dim_all
    GROUP BY
        dish_code
)

SELECT
    t.dish_code,
    t.dish_name AS input_dish_name,

    d.dish_unicode,
    d.dim_dish_name,
    d.latest_ds,
    d.ds_cnt,

    NVL(s.dish_unicode_cnt, 0) AS dish_unicode_cnt,

    CASE
        WHEN d.dish_unicode IS NULL THEN '未匹配'
        WHEN s.dish_unicode_cnt > 1 THEN '一码多unicode'
        ELSE '唯一unicode'
    END AS match_status
FROM target_dish_code t
LEFT JOIN dish_dim_all d
  ON t.dish_code = d.dish_code
LEFT JOIN dish_code_summary s
  ON t.dish_code = s.dish_code
ORDER BY
    t.dish_code,
    d.latest_ds DESC,
    d.dish_unicode
;







-- 综合偏差率
WITH base AS (
    SELECT
        SUBSTR(a.ds, 1, 8) AS calc_date,
        a.store_code,
        a.shop_id,
        a.parent_category_id,
        a.material_code,
        a.material_name,

        -- 优化前预测值
        a.predict_order AS old_predict_order,

        -- 优化后预测值
        h.predict_order AS new_predict_order,

        -- 实际订货值
        sso.calc_date_real_order_label AS actual_order,

        -- 优化前偏差
        a.predict_order - sso.calc_date_real_order_label AS old_positive_diff,
        sso.calc_date_real_order_label - a.predict_order AS old_negative_diff,
        ABS(a.predict_order - sso.calc_date_real_order_label) AS old_abs_diff,

        -- 优化后偏差
        h.predict_order - sso.calc_date_real_order_label AS new_positive_diff,
        sso.calc_date_real_order_label - h.predict_order AS new_negative_diff,
        ABS(h.predict_order - sso.calc_date_real_order_label) AS new_abs_diff

    FROM argo_2.ads_algo_material_recommend_check_df a

    INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
        ON  a.shop_id = sso.shop_id
        AND a.parent_category_id = sso.parent_category_id
        AND a.material_code = sso.material_code
        AND sso.calc_date = SUBSTR(a.ds, 1, 8)
        AND sso.ds = CONCAT(
            REPLACE(
                CAST(DATE_ADD(TO_DATE(SUBSTR(a.ds, 1, 8), 'yyyymmdd'), 1) AS STRING),
                '-',
                ''
            ),
            '10'
        )

    LEFT JOIN argo_2_dev.dwd_short_shelf_items_order_hurdle_model_di h
        ON  a.shop_id = h.shop_id
        AND a.material_code = h.material_code
        AND h.ds = SUBSTR(a.ds, 1, 8)

    WHERE a.ds BETWEEN '${start_date}11' AND '${end_date}11'
      AND SUBSTR(a.ds, 9, 2) = '11'
      AND h.ds BETWEEN '${start_date}' AND '${end_date}'
      AND a.predict_order IS NOT NULL
      AND h.predict_order IS NOT NULL
      AND sso.calc_date_real_order_label IS NOT NULL
)

SELECT
    '${start_date}' AS start_date,
    '${end_date}' AS end_date,

    COUNT(*) AS sample_cnt,
    COUNT(DISTINCT calc_date) AS day_cnt,
    COUNT(DISTINCT shop_id) AS shop_cnt,
    COUNT(DISTINCT material_code) AS material_cnt,
    -- 综合偏差率
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(old_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS old_composite_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(new_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS new_composite_deviation_rate,
    -- 正负向偏差率
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN old_predict_order > actual_order
                    THEN old_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN new_predict_order > actual_order
                    THEN new_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > old_predict_order
                    THEN actual_order - old_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_negative_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > new_predict_order
                    THEN actual_order - new_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_negative_deviation_rate,

    -- =========================
    -- 综合 case 率对比
    -- case 口径：
    -- actual_order > 0
    -- abs_diff > 5
    -- abs_diff / actual_order > 0.2
    -- =========================
    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND old_predict_order IS NOT NULL
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_composite_case_rate,
    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND new_predict_order IS NOT NULL
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_composite_case_rate,
    -- 正向 badcase 率
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND old_predict_order - actual_order > 5
                AND (old_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_positive_badcase_rate,
    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND new_predict_order - actual_order > 5
                AND (new_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_positive_badcase_rate,
    -- 负向 badcase 率
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - old_predict_order > 5
                AND (actual_order - old_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_negative_badcase_rate,

    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - new_predict_order > 5
                AND (actual_order - new_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_negative_badcase_rate

FROM base;





-- 综合偏差率：旧预测 / 新预测 / 运营推荐 三方对比
WITH recommend_by_yy AS (
    -- 运营推荐量：按 data_id 关联推荐明细，再乘规格比例换算到物料维度
    SELECT
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8) AS calc_date,
        SUM(NVL(a.recommend, 0) * NVL(b.spec_proportion, 1)) AS yy_recommend
    FROM (
        SELECT
            data_id,
            recommend,
            ds
        FROM argo_2.dwd_seal_stock_extract_check_df_transfer
        WHERE SUBSTR(ds, 1, 8) BETWEEN '${start_date}' AND '${end_date}'
          AND SUBSTR(ds, 9, 2) IN ('10', '17')
          AND check_status = '2'
          AND type IN ('experiment02', 'experiment01', 'cutorder', 'vegetable')
          AND status IN ('0', '3')
    ) a
    LEFT JOIN (
        SELECT DISTINCT
            data_id,
            shop_id,
            material_code,
            spec_proportion
        FROM argo_2.ads_algo_material_recommend_check_df
        WHERE SUBSTR(ds, 1, 8) BETWEEN '${start_date}' AND '${end_date}'
    ) b
        ON a.data_id = b.data_id
    WHERE b.shop_id IS NOT NULL
      AND b.material_code IS NOT NULL
    GROUP BY
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8)
),

base AS (
    SELECT
        SUBSTR(a.ds, 1, 8) AS calc_date,
        a.store_code,
        a.shop_id,
        a.parent_category_id,
        a.material_code,
        a.material_name,

        -- 优化前预测值
        a.predict_order AS old_predict_order,

        -- 优化后预测值
        h.predict_order AS new_predict_order,

        -- 运营推荐量
        yy.yy_recommend AS yy_recommend,

        -- 实际订货值
        sso.calc_date_real_order_label AS actual_order,

        -- 优化前偏差
        a.predict_order - sso.calc_date_real_order_label AS old_positive_diff,
        sso.calc_date_real_order_label - a.predict_order AS old_negative_diff,
        ABS(a.predict_order - sso.calc_date_real_order_label) AS old_abs_diff,

        -- 优化后偏差
        h.predict_order - sso.calc_date_real_order_label AS new_positive_diff,
        sso.calc_date_real_order_label - h.predict_order AS new_negative_diff,
        ABS(h.predict_order - sso.calc_date_real_order_label) AS new_abs_diff,

        -- 运营推荐偏差
        yy.yy_recommend - sso.calc_date_real_order_label AS yy_positive_diff,
        sso.calc_date_real_order_label - yy.yy_recommend AS yy_negative_diff,
        ABS(yy.yy_recommend - sso.calc_date_real_order_label) AS yy_abs_diff

    FROM argo_2.ads_algo_material_recommend_check_df a

    INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
        ON  a.shop_id = sso.shop_id
        AND a.parent_category_id = sso.parent_category_id
        AND a.material_code = sso.material_code
        AND sso.calc_date = SUBSTR(a.ds, 1, 8)
        AND sso.ds = CONCAT(
            REPLACE(
                CAST(DATE_ADD(TO_DATE(SUBSTR(a.ds, 1, 8), 'yyyymmdd'), 1) AS STRING),
                '-',
                ''
            ),
            '10'
        )

    LEFT JOIN argo_2_dev.dwd_short_shelf_items_order_hurdle_model_di h
        ON  a.shop_id = h.shop_id
        AND a.material_code = h.material_code
        AND h.ds = SUBSTR(a.ds, 1, 8)

    LEFT JOIN recommend_by_yy yy
        ON  a.shop_id = yy.shop_id
        AND a.material_code = yy.material_code
        AND SUBSTR(a.ds, 1, 8) = yy.calc_date

    WHERE a.ds BETWEEN '${start_date}11' AND '${end_date}11'
      AND SUBSTR(a.ds, 9, 2) = '11'
      AND h.ds BETWEEN '${start_date}' AND '${end_date}'
      AND a.predict_order IS NOT NULL
      AND h.predict_order IS NOT NULL
      AND yy.yy_recommend IS NOT NULL
      AND sso.calc_date_real_order_label IS NOT NULL
)

SELECT
    '${start_date}' AS start_date,
    '${end_date}' AS end_date,

    COUNT(*) AS sample_cnt,
    COUNT(DISTINCT calc_date) AS day_cnt,
    COUNT(DISTINCT shop_id) AS shop_cnt,
    COUNT(DISTINCT material_code) AS material_cnt,

    -- 整体量级
    ROUND(SUM(actual_order), 4) AS actual_total_order,
    ROUND(SUM(old_predict_order), 4) AS old_predict_total_order,
    ROUND(SUM(new_predict_order), 4) AS new_predict_total_order,
    ROUND(SUM(yy_recommend), 4) AS yy_recommend_total_order,

    -- =========================
    -- 综合偏差率
    -- =========================
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(old_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS old_composite_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(new_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS new_composite_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(yy_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS yy_composite_deviation_rate,

    -- =========================
    -- 正向偏差率：预测/推荐偏高
    -- =========================
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN old_predict_order > actual_order
                    THEN old_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN new_predict_order > actual_order
                    THEN new_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN yy_recommend > actual_order
                    THEN yy_recommend - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS yy_positive_deviation_rate,

    -- =========================
    -- 负向偏差率：实际偏高
    -- =========================
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > old_predict_order
                    THEN actual_order - old_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_negative_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > new_predict_order
                    THEN actual_order - new_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_negative_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > yy_recommend
                    THEN actual_order - yy_recommend
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS yy_negative_deviation_rate,

    -- =========================
    -- 综合 case 率
    -- case 口径：
    -- actual_order > 0
    -- abs_diff > 5
    -- abs_diff / actual_order > 0.2
    -- =========================
    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_composite_case_rate,

    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_composite_case_rate,

    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND ABS(NVL(actual_order, 0) - NVL(yy_recommend, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(yy_recommend, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS yy_composite_case_rate,

    -- =========================
    -- 正向 badcase 率
    -- =========================
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND old_predict_order - actual_order > 5
                AND (old_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_positive_badcase_rate,

    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND new_predict_order - actual_order > 5
                AND (new_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_positive_badcase_rate,

    ROUND(
        SUM(
            IF(
                yy_recommend IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND yy_recommend - actual_order > 5
                AND (yy_recommend - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS yy_positive_badcase_rate,

    -- =========================
    -- 负向 badcase 率
    -- =========================
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - old_predict_order > 5
                AND (actual_order - old_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_negative_badcase_rate,

    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - new_predict_order > 5
                AND (actual_order - new_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_negative_badcase_rate,

    ROUND(
        SUM(
            IF(
                yy_recommend IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - yy_recommend > 5
                AND (actual_order - yy_recommend) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS yy_negative_badcase_rate

FROM base;






WITH base_data AS (
    SELECT
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds BETWEEN '${check_bizdate}'
                 AND TO_CHAR(DATEADD(TO_DATE('${check_bizdate}', 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
      AND dish_type_name1 = '鲜切牛肉'
      AND create_time IS NOT NULL
      AND store_name IN ('北京一百三十六店','北京八十二店','北京四十五店')
    GROUP BY
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

time_parse AS (
    SELECT
        *,

        -- 业务日：08:00 到次日 08:00
        TO_CHAR(DATEADD(create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,

        -- 原始自然时钟分钟，用于判断实际 22:00 后允许沽清
        CAST(SUBSTR(CAST(create_time AS STRING), 12, 2) AS BIGINT) * 60
        + CAST(SUBSTR(CAST(create_time AS STRING), 15, 2) AS BIGINT) AS create_actual_min,

        CASE
            WHEN cancle_time IS NOT NULL THEN
                CAST(SUBSTR(CAST(cancle_time AS STRING), 12, 2) AS BIGINT) * 60
                + CAST(SUBSTR(CAST(cancle_time AS STRING), 15, 2) AS BIGINT)
            ELSE NULL
        END AS cancel_actual_min,

        -- 业务日时间轴分钟：create_time - 8 小时后的分钟
        CAST(SUBSTR(CAST(DATEADD(create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
        + CAST(SUBSTR(CAST(DATEADD(create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT) AS create_biz_min,

        CASE
            WHEN cancle_time IS NOT NULL THEN
                TO_CHAR(DATEADD(cancle_time, -8, 'hh'), 'yyyymmdd')
            ELSE NULL
        END AS cancel_biz_date,

        CASE
            WHEN cancle_time IS NOT NULL THEN
                CAST(SUBSTR(CAST(DATEADD(cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                + CAST(SUBSTR(CAST(DATEADD(cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
            ELSE NULL
        END AS cancel_biz_min,

        REPLACE(SUBSTR(CAST(create_time AS STRING), 1, 10), '-', '') AS create_natural_date,

        CASE
            WHEN cancle_time IS NOT NULL THEN
                REPLACE(SUBSTR(CAST(cancle_time AS STRING), 1, 10), '-', '')
            ELSE NULL
        END AS cancel_natural_date,

        SUBSTR(CAST(create_time AS STRING), 12, 8) AS create_hms,

        CASE
            WHEN cancle_time IS NOT NULL THEN
                SUBSTR(CAST(cancle_time AS STRING), 12, 8)
            ELSE NULL
        END AS cancel_hms

    FROM base_data
),

biz_day_data AS (
    SELECT *
    FROM time_parse
    WHERE biz_date = '${check_bizdate}'
),

sellout_window_calc AS (
    SELECT
        *,

        -- 实际 22:00 以后允许沽清，不纳入修正
        CASE
            WHEN create_actual_min >= 22 * 60 THEN 1
            ELSE 0
        END AS is_allowed_after_22,

        -- 22:00 前创建的才构造修正窗口
        CASE
            WHEN create_actual_min >= 22 * 60 THEN NULL
            ELSE create_biz_min
        END AS sellout_start_min,

        CASE
            WHEN create_actual_min >= 22 * 60 THEN NULL

            WHEN cancle_time IS NULL THEN
                -- 实际 22:00 对应 create_time - 8h 后的业务分钟为 14:00 = 840
                14 * 60 - 1

            WHEN cancel_biz_date > biz_date THEN
                14 * 60 - 1

            ELSE
                CASE
                    -- 如果取消时间超过实际 22:00，则截断到 21:59
                    WHEN cancel_actual_min >= 22 * 60 THEN 14 * 60 - 1

                    -- 否则用取消时间对应的业务分钟
                    ELSE cancel_biz_min
                END
        END AS sellout_end_min,

        -- 原统计 SQL 的同上午取消标记，仅保留为诊断字段，不再直接剔除
        CASE
            WHEN create_natural_date = cancel_natural_date
             AND create_hms >= '08:00:00'
             AND create_hms <  '14:00:00'
             AND cancel_hms >= '08:00:00'
             AND cancel_hms <  '14:00:00'
            THEN 1
            ELSE 0
        END AS same_morning_cancel_flag,

        -- 原统计 SQL 的同晚市取消标记，仅保留为诊断字段，不再直接剔除
        CASE
            WHEN create_natural_date = cancel_natural_date
             AND create_hms >= '17:00:00'
             AND create_hms <  '23:00:00'
             AND cancel_hms >= '17:00:00'
             AND cancel_hms <  '23:00:00'
            THEN 1
            ELSE 0
        END AS same_evening_cancel_flag

    FROM biz_day_data
),

sellout_valid AS (
    SELECT
        *,

        CASE
            WHEN sellout_start_min IS NOT NULL
             AND sellout_end_min IS NOT NULL
             AND sellout_start_min <= sellout_end_min
            THEN sellout_end_min - sellout_start_min + 1
            ELSE 0
        END AS sellout_window_minutes,

        CASE
            WHEN sellout_start_min IS NOT NULL
             AND sellout_end_min IS NOT NULL
             AND sellout_start_min <= sellout_end_min
            THEN 1
            ELSE 0
        END AS is_model_effective,

        CASE
            WHEN sellout_start_min IS NOT NULL
             AND sellout_end_min IS NOT NULL
             AND sellout_start_min <= sellout_end_min
             AND sellout_end_min - sellout_start_min + 1 < 30
            THEN 1
            ELSE 0
        END AS is_short_window_lt_30min

    FROM sellout_window_calc
),

agg_store_dish AS (
    SELECT
        biz_date,
        store_name,
        store_code,
        dish_code,
        dish_name,

        COUNT(*) AS raw_sellout_record_cnt,

        SUM(is_allowed_after_22) AS allowed_after_22_cnt,

        SUM(is_model_effective) AS model_effective_record_cnt,

        SUM(sellout_window_minutes) AS effective_window_minutes,

        ROUND(
            SUM(sellout_window_minutes) * 1.0
            / CASE WHEN SUM(is_model_effective) = 0 THEN NULL ELSE SUM(is_model_effective) END,
            2
        ) AS avg_window_minutes,

        SUM(same_morning_cancel_flag) AS same_morning_cancel_cnt,

        SUM(same_evening_cancel_flag) AS same_evening_cancel_cnt,

        SUM(
            CASE
                WHEN same_morning_cancel_flag = 1
                 AND is_model_effective = 1
                THEN 1
                ELSE 0
            END
        ) AS same_morning_cancel_but_model_valid_cnt,

        SUM(
            CASE
                WHEN same_evening_cancel_flag = 1
                 AND is_model_effective = 1
                THEN 1
                ELSE 0
            END
        ) AS same_evening_cancel_but_model_valid_cnt,

        SUM(is_short_window_lt_30min) AS short_window_lt_30min_cnt,

        ROUND(
            SUM(is_model_effective) * 1.0
            / CASE WHEN COUNT(*) = 0 THEN NULL ELSE COUNT(*) END,
            4
        ) AS model_effective_record_ratio,

        ROUND(
            SUM(is_allowed_after_22) * 1.0
            / CASE WHEN COUNT(*) = 0 THEN NULL ELSE COUNT(*) END,
            4
        ) AS allowed_after_22_ratio

    FROM sellout_valid
    GROUP BY
        biz_date,
        store_name,
        store_code,
        dish_code,
        dish_name
),

agg_store_total AS (
    SELECT
        biz_date,
        store_name,
        store_code,
        'ALL' AS dish_code,
        'ALL_鲜切牛肉汇总' AS dish_name,

        COUNT(*) AS raw_sellout_record_cnt,

        SUM(is_allowed_after_22) AS allowed_after_22_cnt,

        SUM(is_model_effective) AS model_effective_record_cnt,

        SUM(sellout_window_minutes) AS effective_window_minutes,

        ROUND(
            SUM(sellout_window_minutes) * 1.0
            / CASE WHEN SUM(is_model_effective) = 0 THEN NULL ELSE SUM(is_model_effective) END,
            2
        ) AS avg_window_minutes,

        SUM(same_morning_cancel_flag) AS same_morning_cancel_cnt,

        SUM(same_evening_cancel_flag) AS same_evening_cancel_cnt,

        SUM(
            CASE
                WHEN same_morning_cancel_flag = 1
                 AND is_model_effective = 1
                THEN 1
                ELSE 0
            END
        ) AS same_morning_cancel_but_model_valid_cnt,

        SUM(
            CASE
                WHEN same_evening_cancel_flag = 1
                 AND is_model_effective = 1
                THEN 1
                ELSE 0
            END
        ) AS same_evening_cancel_but_model_valid_cnt,

        SUM(is_short_window_lt_30min) AS short_window_lt_30min_cnt,

        ROUND(
            SUM(is_model_effective) * 1.0
            / CASE WHEN COUNT(*) = 0 THEN NULL ELSE COUNT(*) END,
            4
        ) AS model_effective_record_ratio,

        ROUND(
            SUM(is_allowed_after_22) * 1.0
            / CASE WHEN COUNT(*) = 0 THEN NULL ELSE COUNT(*) END,
            4
        ) AS allowed_after_22_ratio

    FROM sellout_valid
    GROUP BY
        biz_date,
        store_name,
        store_code
),

final_result AS (
    SELECT * FROM agg_store_total
    UNION ALL
    SELECT * FROM agg_store_dish
)

SELECT
    biz_date,
    store_name,
    store_code,
    dish_code,
    dish_name,

    raw_sellout_record_cnt,
    allowed_after_22_cnt,
    allowed_after_22_ratio,

    model_effective_record_cnt,
    model_effective_record_ratio,

    effective_window_minutes,
    avg_window_minutes,

    same_morning_cancel_cnt,
    same_evening_cancel_cnt,
    same_morning_cancel_but_model_valid_cnt,
    same_evening_cancel_but_model_valid_cnt,

    short_window_lt_30min_cnt

FROM final_result
ORDER BY
    biz_date,
    store_name,
    CASE WHEN dish_code = 'ALL' THEN 0 ELSE 1 END,
    raw_sellout_record_cnt DESC,
    dish_code
;






-- 目的：
-- 对比近14天鲜牛肉库存流水销售出库 与 菜品销量按黄卡/BOM换算出的理论消耗差异
-- 粒度：pos_store_id + biz_date
-- 物料：鲜牛肉 material_code = '1000538'

WITH beef_dish_part_map_rule AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        CAST(is_active AS BIGINT) AS is_active,
        rule_version
    FROM (
        -- explicit：明确部位
        SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004293','1009060','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004294','1009059','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- substitute：可替代主部位
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1009061','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1020016','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014370','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1010274','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014220','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009342','1019688','现煎鲜牛肉饼汉堡','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009343','1019710','现煎鲜牛肉饼汉堡儿童餐','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016901','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016900','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016903','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016902','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017859','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017858','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- other：其他部位
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','70001216','78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- 十一店特例：孜然/沙姜走匙柄
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),

beef_fixed_weight_rule AS (
    SELECT
        dish_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90001866',100
        UNION ALL SELECT '90001871',100
        UNION ALL SELECT '90001872',100
        UNION ALL SELECT '90004293',100
        UNION ALL SELECT '90004294',100

        UNION ALL SELECT '90007851',100
        UNION ALL SELECT '90007856',100
        UNION ALL SELECT '90008060',100
        UNION ALL SELECT '90004292',100
        UNION ALL SELECT '90008018',100
        UNION ALL SELECT '90007409',100
        UNION ALL SELECT '90007424',100
        UNION ALL SELECT '90004669',80

        UNION ALL SELECT '90001868',100
        UNION ALL SELECT '90001870',100
        UNION ALL SELECT '90001874',80
        UNION ALL SELECT '90001873',80
        UNION ALL SELECT '90004495',80
        UNION ALL SELECT '90004499',100
        UNION ALL SELECT '90004500',100
        UNION ALL SELECT '90004496',80
        UNION ALL SELECT '90004497',80
        UNION ALL SELECT '70001216',80
    ) t(dish_code, beef_gram_per_serving)
),

beef_part_weight_override_rule AS (
    SELECT
        dish_code,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90004875','吊龙',50
        UNION ALL SELECT '90004875','肥胼',50
        UNION ALL SELECT '90004875','嫩肉',50

        UNION ALL SELECT '90004338','吊龙',70
        UNION ALL SELECT '90004338','肥胼',70
        UNION ALL SELECT '90004338','嫩肉',70

        UNION ALL SELECT '90005387','吊龙',55
        UNION ALL SELECT '90005387','肥胼',55
        UNION ALL SELECT '90005387','嫩肉',100

        UNION ALL SELECT '90001875','吊龙',50
        UNION ALL SELECT '90001875','肥胼',50
        UNION ALL SELECT '90001875','嫩肉',50
        UNION ALL SELECT '90001875','匙肉',50
    ) t(dish_code, part_code, beef_gram_per_serving)
),

beef_bom_weight_rule_raw AS (
    SELECT
        CAST(dish_unicode AS STRING) AS dish_unicode,
        CAST(stock_usage AS DOUBLE) * 1000 AS beef_gram_per_serving,
        priority,
        ds,
        ROW_NUMBER() OVER (
            PARTITION BY CAST(dish_unicode AS STRING)
            ORDER BY CAST(priority AS BIGINT) ASC, ds DESC
        ) AS rn
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND material_code = '1000538'
      AND CAST(dish_unicode AS STRING) IN (
          '1014221','1014220',
          '1004215',
          '1019688',
          '1019710',
          '1016901','1016900',
          '1016903','1016902',
          '1017859','1017858'
      )
      AND stock_usage IS NOT NULL
),

beef_bom_weight_rule AS (
    SELECT
        dish_unicode,
        beef_gram_per_serving
    FROM beef_bom_weight_rule_raw
    WHERE rn = 1
),

beef_dish_part_rule AS (
    SELECT
        u.store_code,
        u.dish_code,
        u.dish_unicode,
        u.dish_name,
        u.part_class,
        u.part_code,
        CAST(
            COALESCE(
                o.beef_gram_per_serving,
                f.beef_gram_per_serving,
                b.beef_gram_per_serving
            ) AS DOUBLE
        ) AS beef_gram_per_serving,
        u.effective_start_date,
        u.effective_end_date,
        u.is_active,
        u.rule_version
    FROM beef_dish_part_map_rule u
    LEFT JOIN beef_part_weight_override_rule o
      ON u.dish_code = o.dish_code
     AND u.part_code = o.part_code
    LEFT JOIN beef_fixed_weight_rule f
      ON u.dish_code = f.dish_code
    LEFT JOIN beef_bom_weight_rule b
      ON u.dish_unicode = b.dish_unicode
),

rule_active AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        rule_version
    FROM beef_dish_part_rule
    WHERE is_active = 1
      AND '${bizdate}' BETWEEN effective_start_date AND effective_end_date
      AND beef_gram_per_serving IS NOT NULL
),

org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_store AS (
    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name LIKE '%北京%'
      AND store_name IS NOT NULL
),

calendar_day_type_hist AS (
    SELECT
        biz_date,
        week_day,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') < '${bizdate}'
    ) t
    WHERE rn = 1
),

--  1. 库存流水实际消耗
stock_flow_sales_raw AS (
    SELECT
        a.shop_id AS pos_store_id,
        a.shop_name AS store_name,
        a.material_code,
        IF(
            CAST(SUBSTR(CAST(a.change_time AS STRING), 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')
        ) AS biz_date,
        NVL(a.change_amount, 0) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    JOIN target_store ts
      ON TRIM(a.shop_name) = ts.store_name
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_type = 'REDUCE_SALE'
      AND a.material_code = '1000538'
),

stock_flow_sales AS (
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,
        biz_date,
        ABS(ROUND(SUM(change_amount), 6)) AS stock_flow_sale_kg
    FROM stock_flow_sales_raw
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        material_code,
        biz_date
),

--2. 历史菜品销量换算理论消耗
dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -15, 'dd'), 'yyyymmdd')
      AND ds < '${bizdate}'
      AND dish_unicode IS NOT NULL
),

order_dish_history AS (
    SELECT
        o.store_code,
        o.pos_store_id,
        d.dish_code,
        d.dish_unicode,
        TO_CHAR(
            DATEADD(
                FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)),
                -8,
                'hh'
            ),
            'yyyymmdd'
        ) AS biz_date,
        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS sale_qty
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN org_mapping m
      ON o.pos_store_id = m.pos_store_id
    JOIN target_store ts
      ON TRIM(m.store_name) = ts.store_name
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -15, 'dd'), 'yyyymmdd')
      AND o.ds < '${bizdate}'
      AND TO_CHAR(
            DATEADD(
                FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)),
                -8,
                'hh'
            ),
            'yyyymmdd'
          ) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND TO_CHAR(
            DATEADD(
                FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)),
                -8,
                'hh'
            ),
            'yyyymmdd'
          ) < '${bizdate}'
      AND NVL(o.quantity, 0) > 0
    GROUP BY
        o.store_code,
        o.pos_store_id,
        d.dish_code,
        d.dish_unicode,
        TO_CHAR(
            DATEADD(
                FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)),
                -8,
                'hh'
            ),
            'yyyymmdd'
        )
),

dish_sale_rule_candidate AS (
    SELECT
        o.store_code,
        o.pos_store_id,
        o.biz_date,
        o.dish_code,
        o.dish_unicode,
        o.sale_qty,
        r.part_class,
        r.part_code,
        r.beef_gram_per_serving,
        r.rule_version,
        CASE
            WHEN r.store_code = o.store_code THEN 1
            WHEN r.store_code = '*' THEN 2
            ELSE 9
        END AS rule_priority
    FROM order_dish_history o
    JOIN rule_active r
      ON o.dish_unicode = r.dish_unicode
    WHERE r.store_code = o.store_code
       OR r.store_code = '*'
),

dish_sale_rule_match AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        dish_code,
        dish_unicode,
        sale_qty,
        part_class,
        part_code,
        beef_gram_per_serving,
        rule_version
    FROM (
        SELECT
            c.*,
            MIN(rule_priority) OVER (
                PARTITION BY pos_store_id, biz_date, dish_unicode
            ) AS min_rule_priority
        FROM dish_sale_rule_candidate c
    ) t
    WHERE rule_priority = min_rule_priority
),

dish_sale_consumption AS (
    SELECT
        pos_store_id,
        biz_date,
        '1000538' AS material_code,
        ROUND(
            SUM(
                CAST(NVL(sale_qty, 0) AS DOUBLE)
                * NVL(beef_gram_per_serving, 0)
                / 1000.0
                / 0.95
            )
        , 6) AS dish_sale_consume_kg,
        ROUND(SUM(CAST(NVL(sale_qty, 0) AS DOUBLE)), 6) AS related_dish_sale_qty,
        COUNT(DISTINCT dish_unicode) AS related_dish_cnt,
        CONCAT_WS(
            ',',
            SORT_ARRAY(COLLECT_SET(dish_unicode))
        ) AS related_dish_unicode_list
    FROM dish_sale_rule_match
    GROUP BY
        pos_store_id,
        biz_date
),

--3. 历史预测总量，沿用原SQL ds+2对齐口径
hist_total_cap AS (
    SELECT
        pos_store_id,
        biz_date,
        SUM(CAST(forecast_qty AS DOUBLE)) AS hist_total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -16, 'dd'), 'yyyymmdd')
      AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
      AND `type` = 'dish'
      AND material_code = '1000538'
      AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'), 2, 'dd'), 'yyyymmdd')
      AND biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        biz_date
),

--4. 日期骨架：保证库存流水有、菜品销量无，或反过来，都能看到
compare_date_spine AS (
    SELECT
        pos_store_id,
        biz_date
    FROM stock_flow_sales

    UNION

    SELECT
        pos_store_id,
        biz_date
    FROM dish_sale_consumption

    UNION

    SELECT
        pos_store_id,
        biz_date
    FROM hist_total_cap
),

daily_compare AS (
    SELECT
        sp.pos_store_id,
        MAX(m.store_code) AS store_code,
        MAX(m.store_name) AS store_name,
        sp.biz_date,
        COALESCE(c.day_type, 'normal') AS day_type,
        COALESCE(c.peak_day_type, '低峰日') AS peak_day_type,
        COALESCE(c.week_day, '') AS week_day,

        NVL(sf.stock_flow_sale_kg, 0) AS stock_flow_sale_kg,
        NVL(dsc.dish_sale_consume_kg, 0) AS dish_sale_consume_kg,
        NVL(h.hist_total_cap_kg, 0) AS hist_total_cap_kg,

        NVL(dsc.related_dish_sale_qty, 0) AS related_dish_sale_qty,
        NVL(dsc.related_dish_cnt, 0) AS related_dish_cnt,
        MAX(dsc.related_dish_unicode_list) AS related_dish_unicode_list,

        ROUND(
            NVL(sf.stock_flow_sale_kg, 0) - NVL(dsc.dish_sale_consume_kg, 0)
        , 6) AS stock_minus_dish_kg,

        ROUND(
            CASE
                WHEN NVL(dsc.dish_sale_consume_kg, 0) <= 0 THEN NULL
                ELSE NVL(sf.stock_flow_sale_kg, 0) / NVL(dsc.dish_sale_consume_kg, 0)
            END
        , 6) AS stock_div_dish_ratio,

        ROUND(
            CASE
                WHEN NVL(h.hist_total_cap_kg, 0) <= 0 THEN NULL
                ELSE NVL(sf.stock_flow_sale_kg, 0) / NVL(h.hist_total_cap_kg, 0)
            END
        , 6) AS stock_div_hist_pred_factor,

        ROUND(
            CASE
                WHEN NVL(h.hist_total_cap_kg, 0) <= 0 THEN NULL
                ELSE NVL(dsc.dish_sale_consume_kg, 0) / NVL(h.hist_total_cap_kg, 0)
            END
        , 6) AS dish_div_hist_pred_factor,

        CASE
            WHEN NVL(sf.stock_flow_sale_kg, 0) <= 0
             AND NVL(dsc.dish_sale_consume_kg, 0) <= 0
            THEN 'both_zero'

            WHEN NVL(sf.stock_flow_sale_kg, 0) > 0
             AND NVL(dsc.dish_sale_consume_kg, 0) <= 0
            THEN 'stock_only'

            WHEN NVL(sf.stock_flow_sale_kg, 0) <= 0
             AND NVL(dsc.dish_sale_consume_kg, 0) > 0
            THEN 'dish_only'

            WHEN NVL(dsc.dish_sale_consume_kg, 0) > 0
             AND NVL(sf.stock_flow_sale_kg, 0) / NVL(dsc.dish_sale_consume_kg, 0) BETWEEN 0.85 AND 1.15
            THEN 'close_0.85_1.15'

            WHEN NVL(dsc.dish_sale_consume_kg, 0) > 0
             AND NVL(sf.stock_flow_sale_kg, 0) / NVL(dsc.dish_sale_consume_kg, 0) > 1.15
            THEN 'stock_higher'

            WHEN NVL(dsc.dish_sale_consume_kg, 0) > 0
             AND NVL(sf.stock_flow_sale_kg, 0) / NVL(dsc.dish_sale_consume_kg, 0) < 0.85
            THEN 'dish_higher'

            ELSE 'unknown'
        END AS compare_status

    FROM compare_date_spine sp
    LEFT JOIN stock_flow_sales sf
      ON sp.pos_store_id = sf.pos_store_id
     AND sp.biz_date = sf.biz_date
    LEFT JOIN dish_sale_consumption dsc
      ON sp.pos_store_id = dsc.pos_store_id
     AND sp.biz_date = dsc.biz_date
    LEFT JOIN hist_total_cap h
      ON sp.pos_store_id = h.pos_store_id
     AND sp.biz_date = h.biz_date
    LEFT JOIN calendar_day_type_hist c
      ON sp.biz_date = c.biz_date
    LEFT JOIN org_mapping m
      ON sp.pos_store_id = m.pos_store_id
    GROUP BY
        sp.pos_store_id,
        sp.biz_date,
        COALESCE(c.day_type, 'normal'),
        COALESCE(c.peak_day_type, '低峰日'),
        COALESCE(c.week_day, ''),
        NVL(sf.stock_flow_sale_kg, 0),
        NVL(dsc.dish_sale_consume_kg, 0),
        NVL(h.hist_total_cap_kg, 0),
        NVL(dsc.related_dish_sale_qty, 0),
        NVL(dsc.related_dish_cnt, 0)
),

store_day_type_summary AS (
    SELECT
        pos_store_id,
        day_type,

        COUNT(DISTINCT biz_date) AS sample_days,

        SUM(stock_flow_sale_kg) AS stock_flow_sale_sum_kg,
        SUM(dish_sale_consume_kg) AS dish_sale_consume_sum_kg,
        SUM(hist_total_cap_kg) AS hist_total_cap_sum_kg,

        AVG(stock_flow_sale_kg) AS stock_flow_sale_avg_kg,
        AVG(dish_sale_consume_kg) AS dish_sale_consume_avg_kg,

        ROUND(
            CASE
                WHEN SUM(dish_sale_consume_kg) <= 0 THEN NULL
                ELSE SUM(stock_flow_sale_kg) / SUM(dish_sale_consume_kg)
            END
        , 6) AS stock_div_dish_ratio_sum,

        ROUND(
            CASE
                WHEN SUM(hist_total_cap_kg) <= 0 THEN NULL
                ELSE SUM(stock_flow_sale_kg) / SUM(hist_total_cap_kg)
            END
        , 6) AS stock_div_hist_pred_factor_sum,

        ROUND(
            CASE
                WHEN SUM(hist_total_cap_kg) <= 0 THEN NULL
                ELSE SUM(dish_sale_consume_kg) / SUM(hist_total_cap_kg)
            END
        , 6) AS dish_div_hist_pred_factor_sum
    FROM daily_compare
    GROUP BY
        pos_store_id,
        day_type
),

recent_7d_day_type_summary AS (
    SELECT
        pos_store_id,
        day_type,

        COUNT(DISTINCT biz_date) AS recent_7d_sample_days,

        AVG(stock_flow_sale_kg) AS recent_7d_stock_flow_sale_avg_kg,
        AVG(dish_sale_consume_kg) AS recent_7d_dish_sale_consume_avg_kg,

        ROUND(
            CASE
                WHEN SUM(dish_sale_consume_kg) <= 0 THEN NULL
                ELSE SUM(stock_flow_sale_kg) / SUM(dish_sale_consume_kg)
            END
        , 6) AS recent_7d_stock_div_dish_ratio_sum
    FROM daily_compare
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        day_type
)

SELECT
    d.store_code,
    d.store_name,
    d.pos_store_id,
    d.biz_date,
    d.week_day,
    d.day_type,
    d.peak_day_type,

    -- 日维度：库存流水 vs 菜品销量换算
    ROUND(d.stock_flow_sale_kg, 4) AS stock_flow_sale_kg,
    ROUND(d.dish_sale_consume_kg, 4) AS dish_sale_consume_kg,
    ROUND(d.stock_minus_dish_kg, 4) AS stock_minus_dish_kg,
    d.stock_div_dish_ratio,
    d.compare_status,

    -- 历史预测对齐
    ROUND(d.hist_total_cap_kg, 4) AS hist_total_cap_kg,
    d.stock_div_hist_pred_factor,
    d.dish_div_hist_pred_factor,

    -- 菜品覆盖情况
    ROUND(d.related_dish_sale_qty, 4) AS related_dish_sale_qty,
    d.related_dish_cnt,
    d.related_dish_unicode_list,

    -- 近14天同峰型汇总
    s.sample_days AS day_type_sample_days,
    ROUND(s.stock_flow_sale_sum_kg, 4) AS day_type_stock_flow_sum_kg,
    ROUND(s.dish_sale_consume_sum_kg, 4) AS day_type_dish_sale_sum_kg,
    ROUND(s.hist_total_cap_sum_kg, 4) AS day_type_hist_pred_sum_kg,
    ROUND(s.stock_flow_sale_avg_kg, 4) AS day_type_stock_flow_avg_kg,
    ROUND(s.dish_sale_consume_avg_kg, 4) AS day_type_dish_sale_avg_kg,
    s.stock_div_dish_ratio_sum AS day_type_stock_div_dish_ratio_sum,
    s.stock_div_hist_pred_factor_sum AS day_type_stock_div_hist_pred_factor_sum,
    s.dish_div_hist_pred_factor_sum AS day_type_dish_div_hist_pred_factor_sum,

    -- 近7天同峰型趋势
    r.recent_7d_sample_days,
    ROUND(r.recent_7d_stock_flow_sale_avg_kg, 4) AS recent_7d_stock_flow_sale_avg_kg,
    ROUND(r.recent_7d_dish_sale_consume_avg_kg, 4) AS recent_7d_dish_sale_consume_avg_kg,
    r.recent_7d_stock_div_dish_ratio_sum,

    GETDATE() AS etl_time

FROM daily_compare d
LEFT JOIN store_day_type_summary s
  ON d.pos_store_id = s.pos_store_id
 AND d.day_type = s.day_type
LEFT JOIN recent_7d_day_type_summary r
  ON d.pos_store_id = r.pos_store_id
 AND d.day_type = r.day_type
JOIN target_store ts
  ON TRIM(d.store_name) = ts.store_name
ORDER BY
    d.store_name,
    d.biz_date
;




WITH calendar_day_type_hist AS (
    SELECT
        biz_date,
        week_day,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') < '${bizdate}'
    ) t
    WHERE rn = 1
),

stock_flow_sales_raw AS (
    SELECT
        a.shop_id AS pos_store_id,
        a.material_code,
        IF(
            CAST(SUBSTR(CAST(a.change_time AS STRING), 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')
        ) AS biz_date,
        NVL(a.change_amount, 0) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_type = 'REDUCE_SALE'
      AND a.material_code = '1000538'
      AND a.shop_id = '6A6E7A27CCF8A7BE000163E32A49206E'
),

stock_flow_sales AS (
    SELECT
        pos_store_id,
        material_code,
        biz_date,
        ABS(ROUND(SUM(change_amount), 2)) AS stock_flow_sale_kg
    FROM stock_flow_sales_raw
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        material_code,
        biz_date
),

hist_order_cap AS (
    SELECT
        pos_store_id,
        biz_date,
        SUM(CAST(forecast_qty AS DOUBLE)) AS hist_order_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -16, 'dd'), 'yyyymmdd')
      AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
      AND `type` = 'dish'
      AND material_code = '1000538'
      AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'), 2, 'dd'), 'yyyymmdd')
      AND biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
      AND pos_store_id = '6A6E7A27CCF8A7BE000163E32A49206E'
    GROUP BY
        pos_store_id,
        biz_date
)

SELECT
    COALESCE(h.pos_store_id, s.pos_store_id) AS pos_store_id,
    COALESCE(h.biz_date, s.biz_date) AS biz_date,
    c.week_day,
    COALESCE(c.peak_day_type, '低峰日') AS peak_day_type,
    COALESCE(c.day_type, 'normal') AS day_type,
    ROUND(NVL(h.hist_order_cap_kg, 0), 2) AS hist_order_cap_kg,
    ROUND(NVL(s.stock_flow_sale_kg, 0), 2) AS stock_flow_sale_kg,
    ROUND(NVL(s.stock_flow_sale_kg, 0) / NULLIF(h.hist_order_cap_kg, 0), 4) AS actual_pred_ratio
FROM hist_order_cap h
FULL OUTER JOIN stock_flow_sales s
  ON h.pos_store_id = s.pos_store_id
 AND h.biz_date = s.biz_date
LEFT JOIN calendar_day_type_hist c
  ON COALESCE(h.biz_date, s.biz_date) = c.biz_date
ORDER BY biz_date
;


-- 综合偏差率
WITH base AS (
    SELECT
        SUBSTR(a.ds, 1, 8) AS calc_date,
        a.store_code,
        a.shop_id,
        a.parent_category_id,
        a.material_code,
        a.material_name,

        -- 优化前预测值
        a.predict_order AS old_predict_order,

        -- 优化后预测值
        h.predict_order AS new_predict_order,

        -- 实际订货值
        sso.calc_date_real_order_label AS actual_order,

        -- 优化前偏差
        a.predict_order - sso.calc_date_real_order_label AS old_positive_diff,
        sso.calc_date_real_order_label - a.predict_order AS old_negative_diff,
        ABS(a.predict_order - sso.calc_date_real_order_label) AS old_abs_diff,

        -- 优化后偏差
        h.predict_order - sso.calc_date_real_order_label AS new_positive_diff,
        sso.calc_date_real_order_label - h.predict_order AS new_negative_diff,
        ABS(h.predict_order - sso.calc_date_real_order_label) AS new_abs_diff

    FROM argo_2.ads_algo_material_recommend_check_df a

    INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
        ON  a.shop_id = sso.shop_id
        AND a.parent_category_id = sso.parent_category_id
        AND a.material_code = sso.material_code
        AND sso.calc_date = SUBSTR(a.ds, 1, 8)
        AND sso.ds = CONCAT(
            REPLACE(
                CAST(DATE_ADD(TO_DATE(SUBSTR(a.ds, 1, 8), 'yyyymmdd'), 1) AS STRING),
                '-',
                ''
            ),
            '10'
        )

    LEFT JOIN argo_2_dev.dwd_short_shelf_items_order_hurdle_model_di h
        ON  a.shop_id = h.shop_id
        AND a.material_code = h.material_code
        AND h.ds = SUBSTR(a.ds, 1, 8)

    WHERE a.ds BETWEEN '${start_date}11' AND '${end_date}11'
      AND SUBSTR(a.ds, 9, 2) = '11'
      AND h.ds BETWEEN '${start_date}' AND '${end_date}'
      AND a.predict_order IS NOT NULL
      AND h.predict_order IS NOT NULL
      AND sso.calc_date_real_order_label IS NOT NULL
)

SELECT
    '${start_date}' AS start_date,
    '${end_date}' AS end_date,

    COUNT(*) AS sample_cnt,
    COUNT(DISTINCT calc_date) AS day_cnt,
    COUNT(DISTINCT shop_id) AS shop_cnt,
    COUNT(DISTINCT material_code) AS material_cnt,
    -- 综合偏差率
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(old_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS old_composite_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(new_abs_diff) / SUM(actual_order)
        END,
        4
    ) AS new_composite_deviation_rate,
    -- 正负向偏差率
    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN old_predict_order > actual_order
                    THEN old_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN new_predict_order > actual_order
                    THEN new_predict_order - actual_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_positive_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > old_predict_order
                    THEN actual_order - old_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS old_negative_deviation_rate,

    ROUND(
        CASE
            WHEN SUM(actual_order) = 0 THEN NULL
            ELSE SUM(
                CASE
                    WHEN actual_order > new_predict_order
                    THEN actual_order - new_predict_order
                    ELSE 0
                END
            ) / SUM(actual_order)
        END,
        4
    ) AS new_negative_deviation_rate,

    -- =========================
    -- 综合 case 率对比
    -- case 口径：
    -- actual_order > 0
    -- abs_diff > 5
    -- abs_diff / actual_order > 0.2
    -- =========================
    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND old_predict_order IS NOT NULL
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(old_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_composite_case_rate,
    ROUND(
        SUM(
            IF(
                NVL(actual_order, 0) > 0
                AND new_predict_order IS NOT NULL
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) > 5
                AND ABS(NVL(actual_order, 0) - NVL(new_predict_order, 0)) / NVL(actual_order, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_composite_case_rate,
    -- 正向 badcase 率
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND old_predict_order - actual_order > 5
                AND (old_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_positive_badcase_rate,
    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND new_predict_order - actual_order > 5
                AND (new_predict_order - actual_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_positive_badcase_rate,
    -- 负向 badcase 率
    ROUND(
        SUM(
            IF(
                old_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - old_predict_order > 5
                AND (actual_order - old_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS old_negative_badcase_rate,

    ROUND(
        SUM(
            IF(
                new_predict_order IS NOT NULL
                AND NVL(actual_order, 0) > 0
                AND actual_order - new_predict_order > 5
                AND (actual_order - new_predict_order) / actual_order > 0.2,
                1,
                0
            )
        ) / COUNT(1),
        4
    ) AS new_negative_badcase_rate

FROM base;




















SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  ds,
  model
 FROM alg_prd.ads_forecast_dish_sale_evaluation_di
 WHERE ds = '20260623' 
 AND model = 'final' 
 AND dish_code IN  (
     '90002488',
     '90002484',
     "90002485",
     "90002486",
     '90008220'
 )
 ;


SELECT
  customer_code,
  source_code,
  sap_code,
  unit_name,
  unit_code
 FROM argo_2.src_sealstock_gyl_t_customer_product_rel_hf
 WHERE ds = MAX_PT('argo_2.src_sealstock_gyl_t_customer_product_rel_hf')

 ;



SELECT
  pos_store_id,
  store_code,
  material_code,
  material_name,
  material_base_unit_code,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  ds,
  type
 FROM argo_2.dwd_forecast_dish_sale_data_df
 WHERE ds = '20260623' 
 AND type = 'dish' 
 AND material_code IN ('4066736',
'4129763',
'4129763',
'4129763');



WITH beef_dish_rule AS (
    SELECT DISTINCT dish_unicode, dish_code, dish_name
    FROM (
        SELECT '1003921' dish_unicode, '90001866' dish_code, '鲜切吊龙' dish_name
        UNION ALL SELECT '1003927','90001871','鲜切嫩肉'
        UNION ALL SELECT '1003928','90001872','鲜切肥胼'
        UNION ALL SELECT '1009060','90004293','臻选鲜切牛肥胼'
        UNION ALL SELECT '1009059','90004294','精选鲜切牛吊龙'
        UNION ALL SELECT '1010714','90004875','臻选鲜切牛三拼'
        UNION ALL SELECT '1009126','90004338','畅享鲜切牛三拼'
        UNION ALL SELECT '1011472','90005387','尊萃鲜切牛三拼'
        UNION ALL SELECT '1003931','90001875','一次吃全牛肉拼盘'
        UNION ALL SELECT '1016682','90007851','鲜切肥牛'
        UNION ALL SELECT '1016692','90007856','窝蛋鲜牛肉'
        UNION ALL SELECT '1017220','90008060','木姜子鲜牛肉'
        UNION ALL SELECT '1009061','90004292','优选鲜切嫩牛肉'
        UNION ALL SELECT '1020016','90004292','优选鲜切嫩牛肉'
        UNION ALL SELECT '1017172','90008018','双椒鲜牛肉'
        UNION ALL SELECT '1015753','90007409','孜然鲜切牛肉'
        UNION ALL SELECT '1015761','90007424','沙姜鲜切牛肉'
        UNION ALL SELECT '1014370','90004669','烤鲜牛肉串'
        UNION ALL SELECT '1014613','90004669','烤鲜牛肉串'
        UNION ALL SELECT '1010274','90004669','烤鲜牛肉串'
        UNION ALL SELECT '1014221','90002013','鲜牛肉丸'
        UNION ALL SELECT '1014220','90002013','鲜牛肉丸'
        UNION ALL SELECT '1004215','90002014','鲜牛筋丸'
        UNION ALL SELECT '1019688','90009342','现煎鲜牛肉饼汉堡'
        UNION ALL SELECT '1019710','90009343','现煎鲜牛肉饼汉堡儿童餐'
        UNION ALL SELECT '1016901','90007904','现炖牛肉鲜蔬料理'
        UNION ALL SELECT '1016900','90007904','现炖牛肉鲜蔬料理'
        UNION ALL SELECT '1016903','90007905','珍味心肝鲜蔬料理'
        UNION ALL SELECT '1016902','90007905','珍味心肝鲜蔬料理'
        UNION ALL SELECT '1017859','90008392','牛肉燕麦鲜蔬料理'
        UNION ALL SELECT '1017858','90008392','牛肉燕麦鲜蔬料理'
        UNION ALL SELECT '1003923','90001868','鲜切匙肉'
        UNION ALL SELECT '1003926','90001870','鲜切匙柄'
        UNION ALL SELECT '1003930','90001874','鲜切牛花趾'
        UNION ALL SELECT '1003929','90001873','精选鲜切牛雪花'
        UNION ALL SELECT '1009306','90004495','臻选鲜切牛雪花'
        UNION ALL SELECT '1009310','90004499','臻选鲜切牛匙柄'
        UNION ALL SELECT '1009311','90004500','臻选鲜切牛匙肉'
        UNION ALL SELECT '1009307','90004496','臻选鲜切牛花趾'
        UNION ALL SELECT '1009308','90004497','臻选鲜切胸口朥'
        UNION ALL SELECT '78526','70001216','鲜切胸口朥'
    ) t
),
org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),
target_store AS (
    SELECT DISTINCT TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name LIKE '%北京%'
      AND store_name IS NOT NULL
)

SELECT
    NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
    NVL(m1.store_name, m2.store_name) AS store_name,
    COALESCE(a.store_code, '__UNKNOWN__') AS forecast_store_code,
    REPLACE(a.dish_unicode, 'pg_', '') AS dish_unicode,
    r.dish_code,
    r.dish_name,
    a.ds AS biz_date,
    SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty,
    COUNT(*) AS row_cnt
FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
LEFT JOIN org_mapping m1
    ON a.store_code = m1.store_code
LEFT JOIN org_mapping m2
    ON a.store_code = m2.store_old_code
JOIN beef_dish_rule r
    ON REPLACE(a.dish_unicode, 'pg_', '') = r.dish_unicode
JOIN target_store ts
    ON TRIM(NVL(m1.store_name, m2.store_name)) = ts.store_name
WHERE a.model = 'final'
  AND a.ds > '${bizdate}'
  AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
  AND NVL(a.forecast_qty, 0) >= 0
  -- 单独查某家店时打开这一行
  AND NVL(m1.pos_store_id, m2.pos_store_id) IN (
        '6A6E7A27CCF8A7BE000163E32A49206E',
        '49E73CB00FC64452000163E32A49200E',
        'CE9C66B9D8000000880000000014000B',
        'C133527B74000000A60000000016E000',
        '490EF19730741771000163E32A49203F',
        '461F111F5CF7EC3C000163E06011D090',
        '45E66B47D4F7EC3C000163E06011D03D',
        '476DCE7BDC741771000163E32A49200B',
        'E66F7658D00000008A0000000014B00C',
        '6C48433B70A98302000163E32A492048',
        '6C48433B7AA98302000163E32A49202D',
        '683D24F9C82DB5DB000163E32A492010'
  )
  -- 单独查某天时打开这一行
  -- AND a.ds = '20260625'
GROUP BY
    NVL(m1.pos_store_id, m2.pos_store_id),
    NVL(m1.store_name, m2.store_name),
    COALESCE(a.store_code, '__UNKNOWN__'),
    REPLACE(a.dish_unicode, 'pg_', ''),
    r.dish_code,
    r.dish_name,
    a.ds
ORDER BY
    biz_date,
    store_name,
    forecast_qty DESC;


WITH org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)

SELECT
    a.pos_store_id,
    a.store_code,
    a.dish_unicode,
    a.dish_code,
    a.adb_time AS biz_date,
    SUM(a.forecast_qty) AS dish_forecast_qty,

    COUNT(tb2.material_code) AS bom_hit_cnt,
    SUM(CASE WHEN tb2.material_code = '1000538' THEN 1 ELSE 0 END) AS beef_bom_hit_cnt,

    COUNT(c.material_code) AS unit_hit_cnt,
    SUM(CASE WHEN c.material_code = '1000538' THEN 1 ELSE 0 END) AS beef_unit_hit_cnt,

    COUNT(e.material_code) AS priority_hit_cnt,
    SUM(CASE WHEN e.material_code = '1000538' THEN 1 ELSE 0 END) AS beef_priority_hit_cnt

FROM (
    SELECT
        COALESCE(md1.store_code, md2.store_code) AS store_code,
        COALESCE(md1.pos_store_id, md2.pos_store_id) AS pos_store_id,
        REPLACE(a.dish_unicode,'pg_','') AS dish_unicode,
        a.adb_time,
        a.dish_code,
        SUM(IF(a.dish_type_children_code = '4567', forecast_qty * 1.03, forecast_qty)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    LEFT JOIN org_mapping md1
      ON a.store_code = md1.store_code
    LEFT JOIN org_mapping md2
      ON a.store_code = md2.store_old_code
    WHERE a.ds > '${bizdate}'
      AND a.ds <= '${bizdate_8}'
      AND a.model = 'final'
      AND COALESCE(md1.pos_store_id, md2.pos_store_id)
      = 'C133527B74000000A60000000016E000'
      AND REPLACE(a.dish_unicode,'pg_','') IN (
        -- explicit 明确主部位
        '1003921', -- 鲜切吊龙
        '1003927', -- 鲜切嫩肉
        '1003928', -- 鲜切肥胼
        '1009060', -- 臻选鲜切牛肥胼
        '1009059', -- 精选鲜切牛吊龙

        -- 三拼/拼盘
        '1010714', -- 臻选鲜切牛三拼
        '1009126', -- 畅享鲜切牛三拼
        '1011472', -- 尊萃鲜切牛三拼
        '1003931', -- 一次吃全牛肉拼盘

        -- substitute 可替代主部位
        '1016682', -- 鲜切肥牛
        '1016692', -- 窝蛋鲜牛肉
        '1017220', -- 木姜子鲜牛肉
        '1009061', -- 优选鲜切嫩牛肉
        '1020016', -- 优选鲜切嫩牛肉
        '1017172', -- 双椒鲜牛肉
        '1015753', -- 孜然鲜切牛肉
        '1015761', -- 沙姜鲜切牛肉
        '1014370', -- 烤鲜牛肉串
        '1014613', -- 烤鲜牛肉串
        '1010274', -- 烤鲜牛肉串

        -- other 其他鲜切部位
        '1003923', -- 鲜切匙肉
        '1003926', -- 鲜切匙柄
        '1003930', -- 鲜切牛花趾
        '1003929', -- 精选鲜切牛雪花
        '1009306', -- 臻选鲜切牛雪花
        '1009310', -- 臻选鲜切牛匙柄
        '1009311', -- 臻选鲜切牛匙肉
        '1009307', -- 臻选鲜切牛花趾
        '1009308', -- 臻选鲜切胸口朥
        '78526'    -- 鲜切胸口朥
    )
    GROUP BY
        COALESCE(md1.store_code, md2.store_code),
        COALESCE(md1.pos_store_id, md2.pos_store_id),
        REPLACE(a.dish_unicode,'pg_',''),
        a.adb_time,
        a.dish_code
) a
LEFT JOIN argo_2.dwd_jxc_tb_fgd_hf tb2
  ON a.dish_unicode = tb2.dish_unicode
 AND a.pos_store_id = tb2.pos_store_id
 AND tb2.ds = '${bizdatehh}'
LEFT JOIN argo_2.dwd_jxc_scm_material_unit_base_df c
  ON tb2.material_code = c.material_code
 AND tb2.stock_unit_code = c.material_unit_code
 AND c.ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
LEFT JOIN argo_2.dwd_jxc_priority_hf e
  ON tb2.material_code = e.material_code
 AND a.pos_store_id = e.pos_store_id
 AND a.dish_unicode = e.dish_unicode
 AND tb2.materia_relate_id = e.materia_relate_id
 AND e.ds = '${bizdatehh}'
GROUP BY
    a.pos_store_id,
    a.store_code,
    a.dish_unicode,
    a.dish_code,
    a.adb_time
HAVING
    SUM(a.forecast_qty) > 0
    AND (
        SUM(CASE WHEN tb2.material_code = '1000538' THEN 1 ELSE 0 END) = 0
        OR SUM(CASE WHEN c.material_code = '1000538' THEN 1 ELSE 0 END) = 0
        OR SUM(CASE WHEN e.material_code = '1000538' THEN 1 ELSE 0 END) = 0
    )
ORDER BY
    biz_date,
    pos_store_id,
    dish_forecast_qty DESC;

SELECT
    pos_store_id,
    store_code,
    dish_unicode,
    material_code,
    materia_relate_id
FROM argo_2.dwd_jxc_priority_hf
WHERE ds='${bizdatehh}'
  AND pos_store_id='C133527B74000000A60000000016E000'
  AND dish_unicode IN ('1009059','1009061','1009306','1009060')
ORDER BY dish_unicode, material_code;

SELECT
    pos_store_id,
    store_code,
    dish_unicode,
    dish_code,
    material_code,
    material_name,
    materia_relate_id,
    stock_usage,
    stock_unit_code
FROM argo_2.dwd_jxc_tb_fgd_hf
WHERE ds='${bizdatehh}'
  AND pos_store_id='C133527B74000000A60000000016E000'
  AND dish_unicode IN ('1009059','1009061','1009306','1009060')
  AND material_code='1000538'
ORDER BY dish_unicode;


SELECT
    pos_store_id,
    dish_unicode,
    material_code,
    materia_relate_id
    --priority
FROM argo_2.dwd_jxc_priority_hf
WHERE ds='2026062210'
  AND pos_store_id='C133527B74000000A60000000016E000'
  AND dish_unicode IN (
      '1009059',
      '1009060',
      '1009061',
      '1009306'
  )
ORDER BY dish_unicode,material_code;



SELECT
    pos_store_id,
    biz_date,
    `type`,
    material_code,
    material_base_unit_code,
    SUM(CAST(forecast_qty AS DOUBLE)) AS qty
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds = MAX_PT('argo_2.dwd_forecast_dish_sale_data_df')
  AND biz_date = '20260625'
  AND pos_store_id = 'C133527B74000000A60000000016E000'
GROUP BY
    pos_store_id,
    biz_date,
    `type`,
    material_code,
    material_base_unit_code
ORDER BY
    `type`,
    material_code;


SELECT
    pos_store_id,
    biz_date,
    SUM(CAST(forecast_qty AS DOUBLE)) AS total_cap_kg
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds = MAX_PT('argo_2.dwd_forecast_dish_sale_data_df')
  AND type = 'dish'
  AND material_code = '1000538'
  AND biz_date = '20260625'
  AND pos_store_id = 'C133527B740000000A60000000016E000'
GROUP BY pos_store_id,biz_date;


SELECT
  pos_store_id,
  store_code,
  material_code,
  material_name,
  material_base_unit_code,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  ds,
  type
 FROM argo_2.dwd_forecast_dish_sale_data_df
 WHERE ds = '20260623' 
    AND material_code = '1000538'
    AND biz_date > '${bizdate}'
    AND biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    AND pos_store_id IN (
        '6A6E7A27CCF8A7BE000163E32A49206E',
        '49E73CB00FC64452000163E32A49200E',
        'CE9C66B9D8000000880000000014000B',
        'C133527B74000000A60000000016E000',
        '490EF19730741771000163E32A49203F',
        '461F111F5CF7EC3C000163E06011D090',
        '45E66B47D4F7EC3C000163E06011D03D',
        '476DCE7BDC741771000163E32A49200B',
        'E66F7658D00000008A0000000014B00C',
        '6C48433B70A98302000163E32A492048',
        '6C48433B7AA98302000163E32A49202D',
        '683D24F9C82DB5DB000163E32A492010'
    )
 ;
SELECT
    pos_store_id,
    biz_date,
    MAX(material_base_unit_code) AS material_base_unit_code,
    SUM(CAST(forecast_qty AS DOUBLE)) AS total_cap_kg
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds = '20260622'
    AND type = 'dish'
    AND material_code = '1000538'
    --AND biz_date > '${bizdate}'
    --AND biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    AND pos_store_id IN (
        '6A6E7A27CCF8A7BE000163E32A49206E',
        '49E73CB00FC64452000163E32A49200E',
        'CE9C66B9D8000000880000000014000B',
        'C133527B74000000A60000000016E000',
        '490EF19730741771000163E32A49203F',
        '461F111F5CF7EC3C000163E06011D090',
        '45E66B47D4F7EC3C000163E06011D03D',
        '476DCE7BDC741771000163E32A49200B',
        'E66F7658D00000008A0000000014B00C',
        '6C48433B70A98302000163E32A492048',
        '6C48433B7AA98302000163E32A49202D',
        '683D24F9C82DB5DB000163E32A492010'
    )
GROUP BY pos_store_id, biz_date;


SELECT
    MIN(biz_date) AS min_biz_date,
    MAX(biz_date) AS max_biz_date
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds='20260623'
  AND material_code='1000538'
  AND type='dish';


SELECT
    pos_store_id,
    biz_date,
    material_code,
    material_base_unit_code,
    SUM(CAST(forecast_qty AS DOUBLE)) AS qty
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds='20260623'
AND material_code = '1000538'
 --AND biz_date='20260625'
  AND pos_store_id IN (
    '401B43A90B77ACE2000163E06628F06C',
    'C133527B740000000A60000000016E000'
    -- '476DCE7BDC741771000163E32A49200B'
  )
GROUP BY pos_store_id,biz_date,material_code,material_base_unit_code
ORDER BY pos_store_id, material_code;



-- 规则和未来销量预测
WITH beef_dish_part_map_rule AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        CAST(is_active AS BIGINT) AS is_active,
        rule_version
    FROM (
        -- explicit：明确部位（含三拼）
        SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004293','1009060','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004294','1009059','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- substitute：可替代主部位
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1009061','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1020016','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014370','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1010274','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014220','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009342','1019688','现煎鲜牛肉饼汉堡','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009343','1019710','现煎鲜牛肉饼汉堡儿童餐','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016901','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016900','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016903','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016902','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017859','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017858','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- other：其他部位
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','70001216','78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        -- 十一店特例：孜然鲜切牛肉、沙姜鲜切牛肉使用匙柄部位
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),
beef_fixed_weight_rule AS (
	-- 黄卡有的走黄卡逻辑
    SELECT
        dish_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90001866',100
        UNION ALL SELECT '90001871',100
        UNION ALL SELECT '90001872',100
        UNION ALL SELECT '90004293',100
        UNION ALL SELECT '90004294',100

        UNION ALL SELECT '90007851',100
        UNION ALL SELECT '90007856',100
        UNION ALL SELECT '90008060',100
        UNION ALL SELECT '90004292',100
        UNION ALL SELECT '90008018',100
        UNION ALL SELECT '90007409',100
        UNION ALL SELECT '90007424',100
        UNION ALL SELECT '90004669',80

        UNION ALL SELECT '90001868',100
        UNION ALL SELECT '90001870',100
        UNION ALL SELECT '90001874',80
        UNION ALL SELECT '90001873',80
        UNION ALL SELECT '90004495',80
        UNION ALL SELECT '90004499',100
        UNION ALL SELECT '90004500',100
        UNION ALL SELECT '90004496',80
        UNION ALL SELECT '90004497',80
        UNION ALL SELECT '70001216',80
    ) t(dish_code,beef_gram_per_serving)
),
beef_part_weight_override_rule AS (
	-- 三拼四拼走黄卡逻辑
    SELECT
        dish_code,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90004875','吊龙',50
        UNION ALL SELECT '90004875','肥胼',50
        UNION ALL SELECT '90004875','嫩肉',50

        UNION ALL SELECT '90004338','吊龙',70
        UNION ALL SELECT '90004338','肥胼',70
        UNION ALL SELECT '90004338','嫩肉',70

        UNION ALL SELECT '90005387','吊龙',55
        UNION ALL SELECT '90005387','肥胼',55
        UNION ALL SELECT '90005387','嫩肉',100

        UNION ALL SELECT '90001875','吊龙',50
        UNION ALL SELECT '90001875','肥胼',50
        UNION ALL SELECT '90001875','嫩肉',50
        UNION ALL SELECT '90001875','匙肉',50
    ) t(dish_code,part_code,beef_gram_per_serving)
),
beef_bom_weight_rule_raw AS (
	-- 黄卡没有的走BOM逻辑
    SELECT
        CAST(dish_unicode AS STRING) AS dish_unicode,
        CAST(stock_usage AS DOUBLE) * 1000 AS beef_gram_per_serving,
        priority,
        ds,
        ROW_NUMBER() OVER (
            PARTITION BY CAST(dish_unicode AS STRING)
            ORDER BY CAST(priority AS BIGINT) ASC, ds DESC
        ) AS rn
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND material_code = '1000538'
      AND CAST(dish_unicode AS STRING) IN (
          '1014221','1014220',
          '1004215',
          '1019688',
          '1019710',
          '1016901','1016900',
          '1016903','1016902',
          '1017859','1017858'
      )
      AND stock_usage IS NOT NULL
),
beef_bom_weight_rule AS (
    SELECT
        dish_unicode,
        beef_gram_per_serving
    FROM beef_bom_weight_rule_raw
    WHERE rn = 1
),
beef_dish_part_rule AS (
    SELECT
        u.store_code,
        u.dish_code,
        u.dish_unicode,
        u.dish_name,
        u.part_class,
        u.part_code,
        CAST(
            COALESCE(
                o.beef_gram_per_serving,
                f.beef_gram_per_serving,
                b.beef_gram_per_serving
            ) AS DOUBLE
        ) AS beef_gram_per_serving,
        u.effective_start_date,
        u.effective_end_date,
        u.is_active,
        u.rule_version,
        GETDATE() AS etl_time
    FROM beef_dish_part_map_rule u
    LEFT JOIN beef_part_weight_override_rule o
      ON u.dish_code = o.dish_code
     AND u.part_code = o.part_code
    LEFT JOIN beef_fixed_weight_rule f
      ON u.dish_code = f.dish_code
    LEFT JOIN beef_bom_weight_rule b
      ON u.dish_unicode = b.dish_unicode
),
rule_active AS (
    SELECT
        r.store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        CAST(r.beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        r.rule_version
    FROM beef_dish_part_rule r
    WHERE r.is_active = 1
      AND '${bizdate}' BETWEEN r.effective_start_date AND r.effective_end_date
),
org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
		store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),
target_store AS (
    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name LIKE '%北京%'
      AND store_name IS NOT NULL
),
store_main_part_forbid AS (
    -- 门店主部位禁用配置：北京十一店不售卖吊龙
    SELECT
        '100995' AS store_code,
        '吊龙' AS part_code,
        '20200101' AS effective_start_date,
        '20991231' AS effective_end_date,
        1 AS is_active
),
--这段菜品预测需要优化
forecast_dish AS (
    SELECT
        COALESCE(a.store_code, '__UNKNOWN__') AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
		a.dish_unicode,
        a.ds AS biz_date,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.model = 'final'
      AND a.ds > '${bizdate}'
      AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
      AND NVL(a.forecast_qty, 0) >= 0
    GROUP BY
        COALESCE(a.store_code, '__UNKNOWN__'),
		NVL(m1.pos_store_id, m2.pos_store_id),
		a.dish_unicode,
        a.ds
),
-- 门店菜品在售状态过滤
dish_sale_status AS (
    SELECT
        store_code,
		pos_store_id,
        dish_unicode
    FROM (
        SELECT
            store_code,
			pos_store_id,
            dish_unicode,
            is_sale,
            is_delete,
            ROW_NUMBER() OVER (
                PARTITION BY pos_store_id, dish_unicode
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND material_code = '1000538'
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
),
-- 只保留当前门店仍在售的鲜牛肉相关菜品预测
forecast_dish_valid AS (
    SELECT
        f.pos_store_id,
		f.store_code,
        f.dish_unicode,
        f.biz_date,
        f.forecast_qty
    FROM forecast_dish f
    JOIN dish_sale_status s
      ON f.pos_store_id = s.pos_store_id
     AND f.dish_unicode = s.dish_unicode
    WHERE f.pos_store_id <> 'C133532EFC000000A60000000016E000'
),
target_dish AS (
    SELECT DISTINCT
        f.pos_store_id,
        f.store_code,
        r.dish_code,
        f.dish_unicode
    FROM forecast_dish_valid f
    JOIN rule_active r
      ON f.dish_unicode = r.dish_unicode
    WHERE (r.store_code = f.store_code OR r.store_code = '*')
),
-- 订单事实的最小菜品粒度映射：使用 dish_connect_stan_id -> mdm_dish_id 唯一落到 dish_unicode
dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_unicode IS NOT NULL
),
calendar_day_type_hist AS (
    SELECT
        biz_date,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_weekday_hist AS (
    SELECT
        biz_date,
        week_day
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_day_type_future AS (
    SELECT
        biz_date,
        week_day,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') > '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    ) t
    WHERE rn = 1
),
date_peak_type AS (
    SELECT DISTINCT
        biz_date,
        week_day,
        peak_day_type
    FROM calendar_day_type_future
),
forecast_day_type AS (
    SELECT DISTINCT
        f.store_code,
		f.pos_store_id,
        f.dish_unicode,
        f.biz_date,
		c.week_day,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM forecast_dish_valid f
    LEFT JOIN calendar_day_type_future c
      ON f.biz_date = c.biz_date
),
-- 业务规则：
-- 1. 22:00（含）以后允许沽清，不纳入沽清损失修正，22:00 = 1320分钟，因此仅保留 sellout_start_min < 1320，且 sellout_end_min 最大截断到1319
-- 2. baseline 基于卖出小时均值构建：仅使用历史真实卖出且非沽清窗口内的小时
-- 3. 售罄修正只作用于总盘 total_corr_cap_kg，不直接修改单菜原始结构需求
sellout_event_raw AS (
    SELECT
        s.store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        t.dish_unicode,
        TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,
        CASE
            WHEN (
                CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
            ) >= 1320
            THEN NULL
            ELSE (
                CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_start_min,
        CASE
            WHEN s.cancle_time IS NULL THEN 1319
            WHEN TO_CHAR(DATEADD(s.cancle_time, -8, 'hh'), 'yyyymmdd')
                 > TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
            THEN 1319
            ELSE
                CASE
                    WHEN (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    ) > 1319
                    THEN 1319
                    ELSE (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    )
                END
        END AS sellout_end_min
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON NVL(m1.pos_store_id, m2.pos_store_id) = t.pos_store_id
     AND s.dish_code = t.dish_code
    WHERE s.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND s.ds <= '${bizdate}'
      AND s.create_time IS NOT NULL
      AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
      AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') <= '${bizdate}'
),
sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min
    FROM sellout_event_raw
    WHERE sellout_start_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),
sellout_event_tagged AS (
    SELECT
        e.store_code,
        e.pos_store_id,
        e.dish_unicode,
        e.biz_date,
        e.sellout_start_min,
        e.sellout_end_min,
        CASE
            WHEN LAG(e.sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_unicode, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min
                 <= LAG(sellout_end_min) OVER (
                        PARTITION BY pos_store_id, dish_unicode, biz_date
                        ORDER BY sellout_start_min, sellout_end_min
                    ) + 1
            THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_valid e
),
sellout_event_grouped AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_unicode, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),
sellout_window AS (
    -- 合并同一天内重叠或相邻的多段沽清区间，避免错误拉平成一整段大区间
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_unicode,
        biz_date,
        grp_id
),
sellout_day_flag AS (
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        1 AS is_sellout
    FROM sellout_window
),
actual_hourly_sale AS (
    SELECT
        o.store_code,
		o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT) AS hour_of_day,
        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS observed_hourly_qty
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN target_dish t
      ON o.pos_store_id = t.pos_store_id
     AND d.dish_unicode = t.dish_unicode
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND o.ds <= '${bizdate}'
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') <= '${bizdate}'
    GROUP BY
        o.store_code,
		o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd'),
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT)
),
actual_hourly_tagged AS (
    SELECT
        a.store_code,
		a.pos_store_id,
        a.dish_unicode,
        a.biz_date,
        a.hour_of_day,
        a.observed_hourly_qty,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM actual_hourly_sale a
    LEFT JOIN calendar_day_type_hist c
      ON a.biz_date = c.biz_date
),
actual_daily_tagged AS (
    SELECT
        store_code,
		pos_store_id,
        dish_unicode,
        biz_date,
        day_type,
        SUM(observed_hourly_qty) AS observed_qty
    FROM actual_hourly_tagged
    GROUP BY
        store_code,
		pos_store_id,
        dish_unicode,
        biz_date,
        day_type
),
actual_hourly_non_sellout AS (
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.biz_date,
        a.hour_of_day,
        a.day_type,
        a.observed_hourly_qty
    FROM actual_hourly_tagged a
    WHERE NOT EXISTS (
        SELECT 1
        FROM sellout_window s
        WHERE s.pos_store_id = a.pos_store_id
          AND s.dish_unicode = a.dish_unicode
          AND s.biz_date = a.biz_date
          AND LEAST(s.sellout_end_min, a.hour_of_day * 60 + 59)
              >= GREATEST(s.sellout_start_min, a.hour_of_day * 60)
    )
),
baseline_store_offset_days AS (
    -- 卖出小时均值：仅基于历史上真实卖出的非沽清小时构建 baseline。
    -- 这样可以明显减少中间层保留的数据量，不再生成“门店-菜品-日期-小时”全量骨架。
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.day_type,
        a.hour_of_day,
        COUNT(DISTINCT a.biz_date) AS sample_days,
        AVG(a.observed_hourly_qty) AS baseline_hourly_qty
    FROM actual_hourly_non_sellout a
    GROUP BY
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.day_type,
        a.hour_of_day
),
sellout_window_tagged AS (
    SELECT
        s.store_code,
		s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.sellout_start_min,
        s.sellout_end_min,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM sellout_window s
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
),
sellout_daily_loss AS (
    -- 用行式小时 baseline 直接计算沽清区间损失，避免 22 个小时字段的宽表 CASE 展开
    SELECT
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.day_type,
        SUM(
            CASE
                WHEN NVL(b.sample_days, 0) >= 7
                 AND LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                     >= GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                THEN NVL(b.baseline_hourly_qty, 0)
                     * (
                         LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                         - GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                         + 1
                       ) / 60.0
                ELSE 0
            END
        ) AS lost_qty_raw
    FROM sellout_window_tagged s
    LEFT JOIN baseline_store_offset_days b
      ON s.pos_store_id = b.pos_store_id
     AND s.dish_unicode = b.dish_unicode
     AND s.day_type = b.day_type
    GROUP BY
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.day_type
),
daily_obs_lost AS (
    -- 当日估算少卖量最高不超过实际观察销量的 60%；使用 FULL OUTER JOIN 保留有效目标菜的 0 销量沽清日
	-- 对于全天沽清但实际销量为 0 的菜品，认为更可能是门店当天不售卖/未备货/状态误配置，
	-- 因此不承担少卖损失量，仅作为 sellout 标记参与风险识别。
    SELECT
        COALESCE(a.store_code, l.store_code) AS store_code,
        COALESCE(a.pos_store_id, l.pos_store_id) AS pos_store_id,
        COALESCE(a.dish_unicode, l.dish_unicode) AS dish_unicode,
        COALESCE(a.biz_date, l.biz_date) AS biz_date,
        COALESCE(a.day_type, l.day_type) AS day_type,
        NVL(a.observed_qty, 0) AS observed_qty,
        CASE
            WHEN NVL(l.lost_qty_raw, 0) > NVL(a.observed_qty, 0) * 0.6 THEN NVL(a.observed_qty, 0) * 0.6
            ELSE NVL(l.lost_qty_raw, 0)
        END AS lost_qty_capped,
        NVL(s.is_sellout, CASE WHEN l.biz_date IS NOT NULL THEN 1 ELSE 0 END) AS is_sellout
    FROM actual_daily_tagged a
    FULL OUTER JOIN sellout_daily_loss l
      ON a.pos_store_id = l.pos_store_id
     AND a.dish_unicode = l.dish_unicode
     AND a.biz_date = l.biz_date
     AND a.day_type = l.day_type
    LEFT JOIN sellout_day_flag s
      ON COALESCE(a.pos_store_id, l.pos_store_id) = s.pos_store_id
     AND COALESCE(a.dish_unicode, l.dish_unicode) = s.dish_unicode
     AND COALESCE(a.biz_date, l.biz_date) = s.biz_date
),
dish_correction_factor AS (
	-- 考虑售罄损失之后，真实需求相对实际销量的放大倍数。
    SELECT
        store_code,
		pos_store_id,
        dish_unicode,
        day_type,
        COUNT(DISTINCT biz_date) AS sample_days,
        COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) AS sellout_days,
        SUM(observed_qty) AS observed_qty_sum,
        SUM(lost_qty_capped) AS lost_qty_sum,
        CASE
            WHEN SUM(observed_qty) <= 0 THEN 1.0
            ELSE (SUM(observed_qty) + SUM(lost_qty_capped)) / SUM(observed_qty)
        END AS factor_raw,
        CASE
            WHEN COUNT(DISTINCT biz_date) < 7 THEN 0.0
            WHEN COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date) < 0.10 THEN 0.0
            ELSE LEAST(
                1.0,
                COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date)
            )
        END AS sellout_risk_score
    FROM daily_obs_lost
    GROUP BY
        store_code,
	pos_store_id,
        dish_unicode,
        day_type
),
forecast_dish_corr AS (
	-- 未来预测做售罄修正
    SELECT
        f.store_code,
		f.pos_store_id,
        f.biz_date,
        f.dish_unicode,
		fd.week_day,
        f.forecast_qty AS forecast_qty_raw,
        CASE
            WHEN c.sample_days < 7 THEN 1.0
            WHEN c.factor_raw < 1.0 THEN 1.0
            WHEN c.factor_raw > 1.35 THEN 1.35
            ELSE NVL(c.factor_raw, 1.0)
        END AS sellout_factor,
        NVL(c.sellout_risk_score, 0.0) AS sellout_risk_score,
        ROUND(
            f.forecast_qty
            * (
                1
                + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END
                    - 1
                )
            )
        , 6) AS forecast_qty_corr,
        ROUND(
            f.forecast_qty
            * (
                1
                + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END
                    - 1
                )
            )
            - f.forecast_qty
        , 6) AS sellout_uplift_qty
    FROM forecast_dish_valid f
    LEFT JOIN forecast_day_type fd
      ON f.pos_store_id = fd.pos_store_id
     AND f.dish_unicode = fd.dish_unicode
     AND f.biz_date = fd.biz_date
    LEFT JOIN dish_correction_factor c
      ON f.pos_store_id = c.pos_store_id
     AND f.dish_unicode = c.dish_unicode
     AND COALESCE(fd.day_type, 'normal') = c.day_type
),
forecast_rule_candidate AS (
    SELECT
        f.store_code,
		f.pos_store_id,
        f.biz_date,
		f.week_day,
        r.dish_code,
        f.dish_unicode,
        f.forecast_qty_raw,
		f.forecast_qty_corr,
        f.sellout_risk_score,
        f.sellout_factor,
        f.sellout_uplift_qty,
        r.part_class,
        r.part_code,
        r.beef_gram_per_serving,
        r.rule_version,

        CASE
            WHEN r.store_code = f.store_code THEN 1
            WHEN r.store_code = '*' THEN 2
            ELSE 9
        END AS rule_priority
    FROM forecast_dish_corr f
    JOIN rule_active r
      ON f.dish_unicode = r.dish_unicode
    WHERE r.store_code = f.store_code
       OR r.store_code = '*'
),
forecast_rule_match AS (
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        week_day,
        dish_code,
        dish_unicode,
        forecast_qty_raw,
        forecast_qty_corr,
        sellout_risk_score,
        sellout_factor,
        sellout_uplift_qty,
        part_class,
        part_code,
        beef_gram_per_serving,
        rule_version,
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id, biz_date, dish_unicode, part_class, part_code
            ORDER BY rule_priority
        ) AS rn
    FROM (
        SELECT
            c.*,
            MIN(rule_priority) OVER (
                PARTITION BY pos_store_id, biz_date, dish_unicode
            ) AS min_rule_priority
        FROM forecast_rule_candidate c
    ) t
    WHERE rule_priority = min_rule_priority
),
-- 部位门店真实经营白名单：用历史真实销量判断：该门店在同week_day是否稳定经营该部位菜品
dish_recent_sale_weekday_whitelist AS (
    SELECT
        b.pos_store_id,
        b.dish_unicode,
        c.week_day,
        r.part_class,
        COUNT(DISTINCT CASE
            WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
            THEN b.ds
            ELSE NULL
        END) AS sale_days,
        SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM argo_2.dwd_forecast_dish_basedata_df b
    JOIN calendar_weekday_hist c
      ON b.ds = c.biz_date
    JOIN rule_active r
      ON b.dish_unicode = r.dish_unicode
    WHERE b.ds <= '${bizdate}'
      AND b.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
      AND b.dish_unicode IS NOT NULL
      --AND r.part_class = 'other'
    GROUP BY
        b.pos_store_id,
        b.dish_unicode,
        r.part_class,
        c.week_day
    HAVING
        (
            r.part_class IN ('explicit', 'substitute')
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 2
        )
        OR
        (
            r.part_class = 'other'
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 3
        )
),
force_pass_dish_whitelist AS (
-- 北京新八十六店：近期新售卖、历史无销量的菜品，允许进入预测映射
    SELECT
        '6C48433B70A98302000163E32A492048' AS pos_store_id,
        '1003930' AS dish_unicode,
        'new_sale_no_history' AS pass_reason,
        '20250601' AS effective_start_date,
        '20991231' AS effective_end_date,
        1 AS is_active
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1003929',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1009306',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
    UNION ALL SELECT
        '6C48433B70A98302000163E32A492048',
        '1009307',
        'new_sale_no_history',
        '20250601',
        '20991231',
        1
),
forecast_rule_match_valid AS (
    SELECT
        f.*
    FROM forecast_rule_match f

    LEFT JOIN dish_recent_sale_weekday_whitelist h
      ON f.pos_store_id = h.pos_store_id
     AND f.dish_unicode = h.dish_unicode
     AND f.week_day = h.week_day
     AND f.part_class = h.part_class

    LEFT JOIN force_pass_dish_whitelist nw
      ON f.pos_store_id = nw.pos_store_id
     AND f.dish_unicode = nw.dish_unicode
     AND nw.is_active = 1
     AND '${bizdate}' BETWEEN nw.effective_start_date AND nw.effective_end_date

    LEFT JOIN store_main_part_forbid forb
      ON f.store_code = forb.store_code
     AND f.part_code = forb.part_code
     AND forb.is_active = 1
     AND '${bizdate}' BETWEEN forb.effective_start_date AND forb.effective_end_date

    WHERE f.rn = 1
      AND forb.part_code IS NULL
      AND (
            h.dish_unicode IS NOT NULL      -- 历史有销量，按原逻辑通过
         OR nw.dish_unicode IS NOT NULL     -- 新售菜品，强制通过
      )
),
forecast_correction_summary AS (
	-- 按门店+业务日汇总售罄修正结果得到修正系数
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        ROUND(
            CASE
                WHEN SUM(forecast_qty_raw) <= 0 THEN 1.0
                WHEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw) > 1.0
                THEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw)
                ELSE 1.0
            END
        , 6) AS sellout_factor,
        ROUND(AVG(sellout_risk_score), 6) AS sellout_risk_score
    FROM forecast_rule_match_valid
    GROUP BY
        store_code,
        pos_store_id,
        biz_date
),
part_demand_raw AS (
	-- 原始预测和售罄修正后预测各部位备货需求公斤数
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        dish_code,
        dish_unicode,
        part_class,
        part_code,
        forecast_qty_raw,
        ROUND(
            forecast_qty_raw * NVL(beef_gram_per_serving, 0) / 1000 / 0.95
        , 6) AS demand_raw_kg,
        rule_version
    FROM forecast_rule_match_valid
),
part_agg AS (
	-- 聚合成主部位+other
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        MAX(rule_version) AS rule_version,

        SUM(CASE WHEN part_class = 'explicit' AND part_code = '嫩肉' THEN demand_raw_kg ELSE 0 END) AS tender_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'explicit' AND part_code = '肥胼' THEN demand_raw_kg ELSE 0 END) AS fat_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'explicit' AND part_code = '吊龙' THEN demand_raw_kg ELSE 0 END) AS dragon_explicit_raw_kg,
        SUM(CASE WHEN part_class = 'substitute' THEN demand_raw_kg ELSE 0 END) AS substitute_total_raw_kg,
        SUM(CASE WHEN part_class = 'other' THEN demand_raw_kg ELSE 0 END) AS other_raw_unconstrained_kg,

        ROUND(SUM(demand_raw_kg), 6) AS forecast_raw_total_kg
    FROM part_demand_raw
    GROUP BY store_code, pos_store_id, biz_date
),
main_part_available AS (
    SELECT
        p.store_code,
        p.pos_store_id,
        p.biz_date,

        CASE WHEN SUM(CASE WHEN forb.part_code = '嫩肉' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS tender_available,
        CASE WHEN SUM(CASE WHEN forb.part_code = '肥胼' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS fat_available,
        CASE WHEN SUM(CASE WHEN forb.part_code = '吊龙' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END AS dragon_available,

        (
            CASE WHEN SUM(CASE WHEN forb.part_code = '嫩肉' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 2.0
            + CASE WHEN SUM(CASE WHEN forb.part_code = '肥胼' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 1.0
            + CASE WHEN SUM(CASE WHEN forb.part_code = '吊龙' THEN 1 ELSE 0 END) > 0 THEN 0 ELSE 1 END * 1.0
        ) AS main_part_weight_sum
    FROM part_agg p
    LEFT JOIN store_main_part_forbid forb
      ON p.store_code = forb.store_code
     AND forb.is_active = 1
     AND '${bizdate}' BETWEEN forb.effective_start_date AND forb.effective_end_date
    GROUP BY
        p.store_code,
        p.pos_store_id,
        p.biz_date
),
main_raw AS (
    -- substitute按门店可用主部位动态分摊；默认 2:1:1，禁用部位不参与分摊
    SELECT
        p.store_code,
        p.pos_store_id,
        p.biz_date,
        p.rule_version,
		a.tender_available,
		a.fat_available,
		a.dragon_available,
		a.main_part_weight_sum,

        p.tender_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.tender_available = 1 AND a.main_part_weight_sum > 0
                THEN 2.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_tender_raw_unconstrained_kg,

        p.fat_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.fat_available = 1 AND a.main_part_weight_sum > 0
                THEN 1.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_fat_raw_unconstrained_kg,

        p.dragon_explicit_raw_kg
        + p.substitute_total_raw_kg
          * CASE
                WHEN a.dragon_available = 1 AND a.main_part_weight_sum > 0
                THEN 1.0 / a.main_part_weight_sum
                ELSE 0
            END AS d_dragon_raw_unconstrained_kg,

        p.other_raw_unconstrained_kg,
        p.forecast_raw_total_kg
    FROM part_agg p
    LEFT JOIN main_part_available a
      ON p.pos_store_id = a.pos_store_id
     AND p.biz_date = a.biz_date
),
--鲜牛肉总量并生成三种方案
total_cap AS (
    SELECT
		pos_store_id,
        biz_date,
		MAX(material_base_unit_code) AS material_base_unit_code,
        SUM(CAST(forecast_qty AS DOUBLE)) AS total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds = '${bizdate}'
      AND `type` = 'dish'
      AND material_code = '1000538'
      AND biz_date > '${bizdate}'
      AND biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    GROUP BY pos_store_id, biz_date
),
cap_base AS (
    --拼接主三个部位
    SELECT
        m.store_code,
        m.pos_store_id,
        m.biz_date,
        m.rule_version,
		tender_available,
		fat_available,
		dragon_available,
		main_part_weight_sum,
		NVL(c.material_base_unit_code, '') AS material_base_unit_code,
        m.d_tender_raw_unconstrained_kg,
        m.d_fat_raw_unconstrained_kg,
        m.d_dragon_raw_unconstrained_kg,
        m.other_raw_unconstrained_kg,

        m.forecast_raw_total_kg,
        NVL(c.total_cap_kg, 0) AS total_cap_kg,
        
        ROUND(
            NVL(c.total_cap_kg, 0) * NVL(fc.sellout_factor, 1.0)
            * CASE
                -- 北京新八十三店：高峰先乘1.2
                WHEN m.pos_store_id = '461F111F5CF7EC3C000163E06011D090'
                AND NVL(pt.peak_day_type, '') IN ('高峰日', 'peak', 'PEAK')
                THEN 1.2
                -- 北京二十二店：高低峰都乘0.8
                WHEN m.pos_store_id = 'C133527B74000000A60000000016E000'
                THEN 0.8

                ELSE 1.0
            END
            + CASE
                -- 北京新八十三店：低峰 +2kg
                WHEN m.pos_store_id = '461F111F5CF7EC3C000163E06011D090'
                AND NVL(pt.peak_day_type, '') IN ('低峰日', 'low', 'LOW')
                THEN 2.0
                    + CASE
                        WHEN pt.week_day IN ('周三', '星期三', 'Wednesday', 'WEDNESDAY', '3') THEN 3.0
                        ELSE 0.0
                    END
                -- 北京新八十三店：高峰已乘1.2，后面不加减kg
                WHEN m.pos_store_id = '461F111F5CF7EC3C000163E06011D090'
                AND NVL(pt.peak_day_type, '') IN ('高峰日', 'peak', 'PEAK')
                THEN 0.0
                -- 北京二十二店：已乘0.8，后面不加减kg
                WHEN m.pos_store_id = 'C133527B74000000A60000000016E000'
                THEN 0.0
                -- 北京新八十六店：低峰不加
                WHEN m.pos_store_id IN (
                    '6C48433B70A98302000163E32A492048'   -- 北京新八十六店
                )
                AND NVL(pt.peak_day_type, '') IN ('低峰日', 'low', 'LOW')
                THEN 0.0
                -- 北京新八十六店：高峰加1kg
                WHEN m.pos_store_id IN (
                    '6C48433B70A98302000163E32A492048'   -- 北京新八十六店
                )
                AND NVL(pt.peak_day_type, '') IN ('高峰日', 'peak', 'PEAK')
                THEN 1.0
                -- 北京新四十三店：低峰加1kg
                WHEN m.pos_store_id = '683D24F9C82DB5DB000163E32A492010'
                AND NVL(pt.peak_day_type, '') IN ('低峰日', 'low', 'LOW')
                THEN 1.0
                -- 北京一百店：高低峰都减1kg
                WHEN m.pos_store_id = '49E73CB00FC64452000163E32A49200E'
                THEN -1.0
                -- 其他门店逻辑不调整：仍然加1.5kg
                ELSE 1.5
            END
        , 6) AS total_corr_cap_kg
    FROM main_raw m
    LEFT JOIN total_cap c
      ON m.pos_store_id = c.pos_store_id
     AND m.biz_date = c.biz_date
    LEFT JOIN forecast_correction_summary fc
      ON m.pos_store_id = fc.pos_store_id
     AND m.biz_date = fc.biz_date
	LEFT JOIN date_peak_type pt
	  ON m.biz_date = pt.biz_date
)



SELECT
    m.pos_store_id AS m_pos_store_id,
    m.biz_date AS m_biz_date,
    c.pos_store_id AS c_pos_store_id,
    c.biz_date AS c_biz_date,
    c.total_cap_kg
FROM main_raw m
LEFT JOIN total_cap c
  ON m.pos_store_id = c.pos_store_id
 AND m.biz_date = c.biz_date
WHERE NVL(c.total_cap_kg, 0) = 0;


SELECT
    pos_store_id,
    biz_date,
    SUM(forecast_qty)
FROM argo_2.dwd_forecast_dish_sale_data_df
WHERE ds='${bizdate}'
  AND material_code='1000538'
GROUP BY pos_store_id,biz_date
HAVING SUM(forecast_qty)=0;



SELECT
  pos_store_id,
  store_code,
  material_code,
  material_name,
  material_base_unit_code,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  ds,
  type
 FROM argo_2.dwd_forecast_dish_sale_data_df
 WHERE ds = '20260623' 
      AND `type` = 'dish'
      AND material_code = '1000538';


WITH org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),

coupon_base AS (
    SELECT
        a.range_value,
        a.channel,
        a.store_code,
        a.store_name,
        a.activity_name,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        a.template_id,
        a.sell_price,
        a.origin_price,
        COUNT(*) AS cnt
    FROM uds.ads_mbr_tripartite_coupon_df a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.ds = max_pt('uds.ads_mbr_tripartite_coupon_df')
      AND a.range_type = '天维度'
      AND a.range_value <= '${bizdate}'
      AND a.range_value >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -${month_cnt}, 'mm'), 'yyyymmdd')
      AND a.activity_name IS NOT NULL
      AND TRIM(a.activity_name) <> ''
      AND NVL(m1.pos_store_id, m2.pos_store_id) <> '\N'
      AND a.activity_name LIKE '%增长中心-品牌营销部-运营组%'
      AND a.channel <> '非三方渠道'
    GROUP BY
        a.range_value,
        a.channel,
        a.activity_name,
        a.store_code,
        a.store_name,
        NVL(m1.pos_store_id, m2.pos_store_id),
        a.template_id,
        a.sell_price,
        a.origin_price
)

SELECT *
FROM coupon_base
WHERE cnt > 1;


    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    AND  store_old_code IN(
        '102317'
    )

    ;



SELECT
  dish_code,
  dish_name,
  dish_unicode
 FROM cmdm.dim_itm_dish
 WHERE ds <= '20260615' 
 AND ds >= '20260601'
 and dish_unicode IN (
        '1018421',
        '1018568',
        '1018419',
        '1018568',
        '1018422',
        '1018568',
        '1020636',
        '1021355')
  group by   dish_code,
  dish_name,
  dish_unicode
 ;


SET odps.sql.type.system.odps2 = true;

WITH valid_template_product AS (
    -- 查询区间内有效的兑换券模板商品映射
    SELECT
        template_id,
        template_type,
        item_code,
        item_name
    FROM uds.ads_mbr_dish_coupon_template_info_df
    WHERE ds = max_pt('uds.ads_mbr_dish_coupon_template_info_df')
      AND TO_CHAR(effective_start_time, 'yyyymmdd') <= '20260614'
      AND TO_CHAR(effective_end_time, 'yyyymmdd') >= '20260501'
      AND channel <> '其他'
      AND template_type = '兑换券'
    GROUP BY
        template_id,
        template_type,
        item_code,
        item_name
),

org_mapping AS (
    -- 门店编码映射：用于给三方券主表补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),

coupon_base AS (
    -- 三方券营销活动核销明细
    SELECT
        a.range_type,
        TO_DATE(a.range_value, 'yyyymmdd') AS range_date,
        a.range_value,
        a.channel,
        a.etl_time,
        IF(
            TO_CHAR(a.etl_time, 'yyyymmdd') = TO_CHAR(current_date(), 'yyyymmdd'),
            '已更新',
            '未更新'
        ) AS update_status,

        a.activity_name,
        SPLIT(a.activity_name, '->')[0] AS activity_org,
        SPLIT(a.activity_name, '->')[1] AS activity_type,
        SPLIT(a.activity_name, '->')[2] AS activity_detail,

        NVL(m1.store_code, m2.store_code) AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        NVL(m1.store_name, m2.store_name) AS store_name,

        a.template_id,

        CAST(a.sell_price AS STRING) AS sell_price_copy,
        CAST(a.origin_price AS STRING) AS origin_price_copy,
        a.sell_price,
        a.origin_price,
        a.coupon_num,
        a.pos_actual_bill_money,
        a.pos_origin_bill_money,
        a.hx_mbr_num,
        a.hx_pos_num,
        a.hx_new_mbr,
        a.ch_person_num_30days,
        a.ch_money_30days,
        a.ch_person_num_30_90days,
        a.ch_money_30_90days,
        a.ch_person_num_90_180days,
        a.ch_money_90_180days,
        a.ch_person_num_180days,
        a.ch_money_180days,
        a.busi_table_num_weight,
        a.table_num_assess_weight,
        a.busi_table_cou_weight
    FROM uds.ads_mbr_tripartite_coupon_df a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.ds = max_pt('uds.ads_mbr_tripartite_coupon_df')
      AND a.range_type = '天维度'
      AND a.range_value >= '20260501'
      AND a.range_value <= '20260614'
      AND a.activity_name IS NOT NULL
      AND TRIM(a.activity_name) <> ''
      AND a.activity_name LIKE '%增长中心-品牌营销部-运营组%'
      AND a.coupon_num > 0
      AND a.template_id IN (
          SELECT template_id
          FROM valid_template_product
      )
),

grant_store AS (
    -- 门店授权 / 管理信息
    SELECT
        pos_store_id,
        store_code,
        country_name,
        province_name,
        city_name,
        store_nickname,
        store_no,
        manager_id,
        manager_name,
        store_city_name,
        manager_region_id,
        manager_region_name
    FROM uds.ads_pub_grant_store_df
    WHERE ds = max_pt('uds.ads_pub_grant_store_df')
),

dish AS (
    -- 菜品信息：用模板 item_code 匹配门店菜品 dish_code
    SELECT
        store_code,
        dish_code,
        dish_name,
        dish_show_name,
        standard_name
    FROM uds.ads_itm_dish_price_info_di
    WHERE ds = max_pt('uds.ads_itm_dish_price_info_di')
      AND dish_code IN (SELECT item_code FROM valid_template_product)
    GROUP BY
        store_code,
        dish_code,
        dish_name,
        dish_show_name,
        standard_name
)


SELECT
    cb.range_type,
    cb.range_date,
    cb.range_value,
    cb.channel,
    cb.etl_time,
    cb.update_status,

    cb.activity_name,
    cb.activity_org,
    cb.activity_type,
    cb.activity_detail,

    cb.store_code,
    cb.pos_store_id,
    cb.store_name,

    gr.country_name,
    gr.province_name,
    gr.city_name,
    gr.store_nickname,
    gr.store_no,
    gr.store_city_name,

    cb.template_id,

    tp.template_type,
    tp.item_code,
    tp.item_name,

    d1.dish_code AS dish_code,
    d1.dish_name AS dish_name,
    d1.dish_show_name AS dish_show_name,
    d1.standard_name AS standard_name,

    cb.sell_price_copy,
    cb.origin_price_copy,
    cb.sell_price,
    cb.origin_price,
    cb.coupon_num,
    cb.pos_actual_bill_money,
    cb.pos_origin_bill_money,
    cb.hx_mbr_num,
    cb.hx_pos_num,
    cb.hx_new_mbr,
    cb.ch_person_num_30days,
    cb.ch_money_30days,
    cb.ch_person_num_30_90days,
    cb.ch_money_30_90days,
    cb.ch_person_num_90_180days,
    cb.ch_money_90_180days,
    cb.ch_person_num_180days,
    cb.ch_money_180days,
    cb.busi_table_num_weight,
    cb.table_num_assess_weight,
    cb.busi_table_cou_weight

FROM coupon_base cb

-- 通过 template_id 补三方商品映射
LEFT JOIN valid_template_product tp
    ON cb.template_id = tp.template_id

-- 通过 pos_store_id 补门店管理信息
LEFT JOIN grant_store gr
    ON cb.pos_store_id = gr.pos_store_id

-- 通过 门店 + 菜品编码 补菜品信息
LEFT JOIN dish d1
    ON cb.store_code = d1.store_code
   AND tp.item_code = d1.dish_code


WHERE cb.activity_detail LIKE '%路相逢%'
--cb.pos_store_id = '6AD57946A9F8A7BE000163E32A492054'

;

SET odps.sql.type.system.odps2 = true;

WITH valid_template_product AS (
    -- 查询区间内有效的兑换券模板商品映射
    SELECT
        template_id,
        template_type,
        item_code,
        item_name,
        TO_CHAR(effective_start_time, 'yyyymmdd') AS effective_start_date,
        TO_CHAR(effective_end_time, 'yyyymmdd') AS effective_end_date
    FROM uds.ads_mbr_dish_coupon_template_info_df
    WHERE ds = max_pt('uds.ads_mbr_dish_coupon_template_info_df')
      AND TO_CHAR(effective_start_time, 'yyyymmdd') <= '20260614'
      AND TO_CHAR(effective_end_time, 'yyyymmdd') >= '20250501'
      AND channel <> '其他'
      AND template_type = '兑换券'
    GROUP BY
        template_id,
        template_type,
        item_code,
        item_name,
		 TO_CHAR(effective_start_time, 'yyyymmdd'),
		 TO_CHAR(effective_end_time, 'yyyymmdd')
),

org_mapping AS (
    -- 门店编码映射：用于给三方券主表补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),

coupon_base AS (
    -- 三方券营销活动核销明细
    SELECT
        a.range_type,
        TO_DATE(a.range_value, 'yyyymmdd') AS range_date,
        a.range_value,
        a.channel,
        a.etl_time,
        IF(
            TO_CHAR(a.etl_time, 'yyyymmdd') = TO_CHAR(current_date(), 'yyyymmdd'),
            '已更新',
            '未更新'
        ) AS update_status,

        a.activity_name,
        SPLIT(a.activity_name, '->')[0] AS activity_org,
        SPLIT(a.activity_name, '->')[1] AS activity_type,
        SPLIT(a.activity_name, '->')[2] AS activity_detail,

        NVL(m1.store_code, m2.store_code) AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        NVL(m1.store_name, m2.store_name) AS store_name,

        a.template_id,

        CAST(a.sell_price AS STRING) AS sell_price_copy,
        CAST(a.origin_price AS STRING) AS origin_price_copy,
        a.sell_price,
        a.origin_price,
        a.coupon_num,
        a.pos_actual_bill_money,
        a.pos_origin_bill_money,
        a.hx_mbr_num,
        a.hx_pos_num,
        a.hx_new_mbr,
        a.ch_person_num_30days,
        a.ch_money_30days,
        a.ch_person_num_30_90days,
        a.ch_money_30_90days,
        a.ch_person_num_90_180days,
        a.ch_money_90_180days,
        a.ch_person_num_180days,
        a.ch_money_180days,
        a.busi_table_num_weight,
        a.table_num_assess_weight,
        a.busi_table_cou_weight
    FROM uds.ads_mbr_tripartite_coupon_df a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.ds = max_pt('uds.ads_mbr_tripartite_coupon_df')
      AND a.range_type = '天维度'
      AND a.range_value >= '20250501'
      AND a.range_value <= '20260614'
      AND a.activity_name IS NOT NULL
      AND TRIM(a.activity_name) <> ''
      AND a.activity_name LIKE '%增长中心-品牌营销部-运营组%'
      --AND a.coupon_num > 0
      AND a.template_id IN (
          SELECT template_id
          FROM valid_template_product
      )
),

grant_store AS (
    -- 门店授权 / 管理信息
    SELECT
        pos_store_id,
        store_code,
        country_name,
        province_name,
        city_name,
        store_nickname,
        store_no,
        manager_id,
        manager_name,
        store_city_name,
        manager_region_id,
        manager_region_name
    FROM uds.ads_pub_grant_store_df
    WHERE ds = max_pt('uds.ads_pub_grant_store_df')
),

package_dish AS (
    -- 套餐 / 商品包信息：shop_id = pos_store_id，dish_code = item_code
    SELECT
        shop_id,
        dish_code AS package_dish_code,
        dish_name AS package_dish_name,
        relate_id AS package_relate_id
    FROM udi.ods_pcm_pro_dish_df
    WHERE ds = '20260614'
      AND dr = 'N'
      AND dish_type = '4'
      AND dish_code IN (
          SELECT item_code
          FROM valid_template_product
      )
    GROUP BY
        shop_id,
        dish_code,
        dish_name,
        relate_id
)

SELECT
    cb.range_type,
    cb.range_date,
    cb.range_value,
    cb.channel,
    cb.etl_time,
    cb.update_status,

    cb.activity_name,
    cb.activity_org,
    cb.activity_type,
    cb.activity_detail,

    cb.store_code,
    cb.pos_store_id,
    cb.store_name,

    gr.country_name,
    gr.province_name,
    gr.city_name,
    gr.store_nickname,
    gr.store_no,
    gr.store_city_name,

    cb.template_id,

    tp.template_type,
    tp.item_code,
    tp.item_name,
    tp.effective_start_date,
    tp.effective_end_date,
    pd.package_dish_code,
    pd.package_dish_name,
    pd.package_relate_id,

    cb.sell_price_copy,
    cb.origin_price_copy,
    cb.sell_price,
    cb.origin_price,
    cb.coupon_num,
    cb.pos_actual_bill_money,
    cb.pos_origin_bill_money,
    cb.hx_mbr_num,
    cb.hx_pos_num,
    cb.hx_new_mbr,
    cb.ch_person_num_30days,
    cb.ch_money_30days,
    cb.ch_person_num_30_90days,
    cb.ch_money_30_90days,
    cb.ch_person_num_90_180days,
    cb.ch_money_90_180days,
    cb.ch_person_num_180days,
    cb.ch_money_180days,
    cb.busi_table_num_weight,
    cb.table_num_assess_weight,
    cb.busi_table_cou_weight

FROM coupon_base cb

-- 通过 template_id 补三方商品映射，template_id 对齐，且核销日期必须落在券模板有效期内
JOIN valid_template_product tp
    ON cb.template_id = tp.template_id
   AND cb.range_value BETWEEN tp.effective_start_date AND tp.effective_end_date

-- 通过 pos_store_id 补门店管理信息
LEFT JOIN grant_store gr
    ON cb.pos_store_id = gr.pos_store_id

LEFT JOIN package_dish pd
    ON cb.pos_store_id = pd.shop_id
   AND tp.item_code = pd.package_dish_code

WHERE  cb.activity_detail LIKE '%路相逢%'
--cb.pos_store_id = '6AD57946A9F8A7BE000163E32A492054'
;





SELECT
  id,
  order_id,
  section_key,
  section_value,
  version,
  create_by,
  update_by,
  create_time,
  update_time,
  data_state,
  ds
 FROM udi.ods_ipms_dish_sales_df
 WHERE ds = '20260614' 
 ;


SELECT
  adb_time,
  template_id,
  template_name,
  template_unified_name,
  person_cou,
  template_note,
  item_code,
  item_name,
  dish_name,
  dish_type_name,
  effective_start_time,
  effective_end_time,
  effective_range,
  template_status,
  template_creator,
  template_create_time,
  template_update_time,
  channel,
  template_type,
  no_use_week,
  no_use_date_list,
  no_use_week_day_list,
  no_use_day_all_list,
  use_day_all_list,
  use_time_range,
  use_days,
  use_sell_days,
  store_name_list,
  store_count,
  region_name_list,
  region_count,
  use_day_week,
  use_date_holiday,
  use_meal_time_period,
  dish_price,
  dish_cost,
  pay_amount,
  profit,
  unified_item_code,
  sell_channel,
  ip_artist_activity_name,
  ds
 FROM uds.ads_mbr_dish_coupon_template_info_df
 WHERE ds = '20260614' 
 LIMIT 1000;


SELECT
  poi_id,
  product_id,
  product_name,
  store_code,
  store_name,
  item_code,
  item_name,
  out_id,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  update_time,
  create_time,
  origin_amount,
  actual_amount,
  show_channel,
  use_date_type,
  day_duration,
  can_no_use_date,
  enable,
  days_of_week,
  holidays,
  date_list,
  holiday_dates,
  use_time_type,
  status,
  time_period,
  template_type,
  dish_code,
  dish_unicode,
  dish_show_name,
  ds
 FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260614' 
 AND dish_code is not null
 LIMIT 1000;




SELECT  shop_id,
        dish_code  AS package_dish_code,
        dish_name  AS package_dish_name,
        relate_id  AS package_relate_id
FROM udi.ods_pcm_pro_dish_df
WHERE ds = '${bizdate}'
  AND dr = 'N'
  AND dish_type = '4'
;


SELECT
  id,
  module_type_id,
  module_type,
  config_values_json,
  effect_time,
  failure_time,
  status,
  create_time,
  update_time,
  config_id,
  priority,
  config_view_json,
  create_name,
  update_name,
  ds
 FROM argo_2.src_scm_config_field_value_group_hf
 WHERE ds = '2026061217' 
 LIMIT 500
 ;




WITH config_package AS (
    SELECT  GET_JSON_OBJECT(config_values_json,'$.configName') AS config,
            GET_JSON_OBJECT(config_values_json,'$.takeEffectBeginTime') AS begintime,
            GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') AS endtime,
            GET_JSON_OBJECT(config_values_json,'$.typeOne') AS typeone,
            GET_JSON_OBJECT(config_values_json,'$.timesNumber') AS timesnumber,
            pg_dish_id AS package_dish_code
    FROM argo_2.src_scm_config_field_value_group_hf
    LATERAL VIEW EXPLODE(
        SPLIT(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    GET_JSON_OBJECT(config_values_json, '$.combinationDishDtos'),
                    '^\\[|\\]$',
                    ''
                ),
                '"',
                ''
            ),
            ','
        )
    ) exploded_table AS pg_dish_id
    WHERE ds = MAX_PT('argo_2.src_scm_config_field_value_group_hf')
      AND config_values_json LIKE '%yxppzcs%'
      AND GET_JSON_OBJECT(config_values_json,'$.typeOne') = '2'
)

SELECT  c.config,
        c.begintime,
        c.endtime,
        c.typeone,
        c.timesnumber,
        c.package_dish_code,
        d.dish_name AS package_dish_name,
        d.relate_id AS package_relate_id,
        d.shop_id
FROM config_package c
LEFT JOIN udi.ods_pcm_pro_dish_df d
       ON c.package_dish_code = d.dish_code
WHERE d.ds = '20260611'
  AND d.dr = 'N'
  AND d.dish_type = '4'
;











SELECT
  doc_month,
  doc_token,
  doc_url,
  doc_title,
  sub_title,
  sale_scene_flag,
  sale_scene_cnt,
  source_table_block_ids,
  source_row_indexes,
  date_type,
  time_period,
  people_num_text,
  people_group,
  product_name,
  planned_price,
  sale_price,
  discount_rate_text,
  use_rule_text,
  sale_start_text,
  sale_end_text,
  verify_valid_text,
  sale_platform,
  sale_start_date,
  sale_end_date,
  verify_start_date,
  verify_end_date,
  is_package_activity,
  package_people_num,
  is_ip_collab_activity,
  is_gift_activity,
  raw_row_text,
  parse_status,
  parse_msg,
  update_time,
  ds
 FROM argo_2_dev.dws_feishu_marketing_plan_item_merge_df
 WHERE ds = '20260608' 
 ;







CREATE TABLE IF NOT EXISTS ods_feishu_wiki_doc_table_cell_raw (
    wiki_token       STRING COMMENT '知识库节点token',
    obj_type         STRING COMMENT 'wiki节点挂载资源类型',
    document_id      STRING COMMENT 'obj_type=docx时，obj_token即document_id',
    document_title   STRING COMMENT '文档标题',
    table_block_id   STRING COMMENT '表格块ID',
    cell_block_id    STRING COMMENT '单元格块ID',
    row_index        BIGINT COMMENT '行号，从0开始',
    col_index        BIGINT COMMENT '列号，从0开始',
    cell_text        STRING COMMENT '单元格文本',
    cell_json        STRING COMMENT '单元格原始JSON',
    table_json       STRING COMMENT '表格块原始JSON',
    wiki_node_json   STRING COMMENT 'wiki节点原始JSON',
    extract_time     STRING COMMENT '抽取时间'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='wiki抽取原始字段落盘'
);

SELECT
  wiki_token,
  obj_type,
  document_id,
  document_title,
  table_block_id,
  cell_block_id,
  row_index,
  col_index,
  cell_text,
  cell_json,
  table_json,
  wiki_node_json,
  extract_time,
  ds
 FROM argo_2_dev.ods_feishu_wiki_doc_table_cell_raw
 WHERE ds = '20260608' 
 AND table_block_id LIKE '%doxcn3DFEvjivOo7mgOpXTXHlyg%'
 ;






CREATE TABLE IF NOT EXISTS ods_feishu_wiki_doc_block_raw (
    wiki_token        STRING COMMENT '知识库节点token',
    obj_type          STRING COMMENT 'wiki节点挂载资源类型',
    document_id       STRING COMMENT '文档ID',
    document_title    STRING COMMENT '文档标题',

    block_id          STRING COMMENT '块ID',
    parent_id         STRING COMMENT '父块ID',
    block_type        BIGINT COMMENT '飞书block_type',
    block_type_name   STRING COMMENT '块类型名称',
    block_order       BIGINT COMMENT '块在blocks返回列表中的顺序',

    block_text        STRING COMMENT '块文本内容',
    has_children      BIGINT COMMENT '是否有子块',
    children_json     STRING COMMENT '子块ID列表JSON',
    block_json        STRING COMMENT '块原始JSON',
    wiki_node_json    STRING COMMENT 'wiki节点原始JSON',
    extract_time      STRING COMMENT '抽取时间'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='wiki抽取文档块原始表'
);


SELECT
  wiki_token,
  obj_type,
  document_id,
  document_title,
  block_id,
  parent_id,
  block_type,
  block_type_name,
  block_order,
  block_text,
  has_children,
  children_json,
  block_json,
  wiki_node_json,
  extract_time,
  ds
 FROM argo_2_dev.ods_feishu_wiki_doc_block_raw
 WHERE ds = '20260608' 
 ;


SELECT
    table_block_id,
    COUNT(*) AS cell_cnt,
    COUNT(DISTINCT CONCAT(row_index, '_', col_index)) AS pos_cnt,
    SUM(CASE WHEN cell_text IS NULL OR TRIM(cell_text) = '' THEN 1 ELSE 0 END) AS raw_blank_cnt,
    SUM(CASE WHEN cell_text_filled IS NULL OR TRIM(cell_text_filled) = '' THEN 1 ELSE 0 END) AS filled_blank_cnt,
    SUM(is_filled) AS filled_cnt
FROM argo_2_dev.dwd_feishu_doc_table_cell_full
WHERE ds='${bizdate}'
GROUP BY table_block_id;


SELECT
    source_type,
    table_block_id,
    COUNT(*) AS row_cnt,
    MIN(row_index) AS min_row_index,
    MAX(row_index) AS max_row_index,

    SUM(
        CASE
            WHEN COALESCE(col_0, '') = ''
             AND COALESCE(col_1, '') = ''
             AND COALESCE(col_2, '') = ''
             AND COALESCE(col_3, '') = ''
             AND COALESCE(col_4, '') = ''
             AND COALESCE(col_5, '') = ''
             AND COALESCE(col_6, '') = ''
             AND COALESCE(col_7, '') = ''
             AND COALESCE(col_8, '') = ''
             AND COALESCE(col_9, '') = ''
             AND COALESCE(col_10, '') = ''
             AND COALESCE(col_11, '') = ''
             AND COALESCE(col_12, '') = ''
             AND COALESCE(col_13, '') = ''
             AND COALESCE(col_14, '') = ''
             AND COALESCE(col_15, '') = ''
             AND COALESCE(col_16, '') = ''
             AND COALESCE(col_17, '') = ''
             AND COALESCE(col_18, '') = ''
             AND COALESCE(col_19, '') = ''
            THEN 1 ELSE 0
        END
    ) AS blank_row_cnt,

    MAX(extract_time) AS extract_time
FROM argo_2_dev.dwd_feishu_doc_table_row_wide
WHERE ds='${bizdate}'
GROUP BY
    source_type,
    table_block_id
ORDER BY
    source_type,
    table_block_id;


SELECT
  wiki_token,
  obj_type,
  document_id,
  document_title,
  table_block_id,
  source_type,
  sheet_token,
  spreadsheet_token,
  sheet_id,
  sheet_title,
  row_index,
  col_0,
  col_1,
  col_2,
  col_3,
  col_4,
  col_5,
  col_6,
  col_7,
  col_8,
  col_9,
  col_10,
  col_11,
  col_12,
  col_13,
  col_14,
  col_15,
  col_16,
  col_17,
  col_18,
  col_19,
  row_text,
  is_blank_row,
  is_header_row,
  is_data_row,
  extract_time,
  ds
 FROM argo_2_dev.dwd_feishu_doc_table_row_wide
 WHERE ds = '20260608' 
 ;

SELECT
  doc_month,
  doc_token,
  doc_url,
  doc_title,
  section_title,
  sub_title,
  table_index,
  table_block_id,
  source_type,
  sheet_title,
  source_row_index,
  date_type,
  time_period,
  people_num_text,
  people_group,
  product_name,
  planned_price,
  sale_price,
  discount_rate_text,
  use_rule_text,
  sale_start_text,
  sale_end_text,
  verify_valid_text,
  sale_platform,
  sale_start_date,
  sale_end_date,
  verify_start_date,
  verify_end_date,
  is_package_activity,
  package_people_num,
  is_ip_collab_activity,
  is_gift_activity,
  raw_row_text,
  parse_status,
  parse_msg,
  update_time,
  ds
 FROM argo_2_dev.dwd_feishu_marketing_plan_item_df
 WHERE ds = '20260608' 
 ;





SELECT
    table_block_id,
    COUNT(*) AS cell_cnt,
    COUNT(DISTINCT CONCAT(row_index, '_', col_index)) AS pos_cnt,
    MIN(row_index) AS min_row_index,
    MAX(row_index) AS max_row_index,
    COUNT(DISTINCT row_index) AS row_cnt
FROM argo_2_dev.dwd_feishu_doc_table_cell_full
WHERE ds='${bizdate}'
  AND source_type='docx_table'
GROUP BY table_block_id
ORDER BY table_block_id;









WITH date_scope AS (
    SELECT
        '20260513' AS start_date,
        '20260607' AS end_date,
        '20260607' AS yesterday,
        '20260513-20260607' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京二十二店' AS store_name
        UNION ALL SELECT '北京一百店'
        UNION ALL SELECT '北京新四十三店'
        -- SELECT '北京一百三十六店' AS store_name
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京四十五店' 
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
      AND dish_code NOT IN (SELECT dish_code FROM dish_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code NOT IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0
              OR COUNT(DISTINCT shop_id) = 0
            THEN NULL
            ELSE ROUND(
                SUM(gross_profit_money)
                / COUNT(DISTINCT busi_date)
                / COUNT(DISTINCT shop_id),
                2
            )
        END AS avg_store_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量 / 销量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_store_daily_gross_profit_money, -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;




WITH date_scope AS (
    SELECT
        '20250513' AS start_date,
        '20250607' AS end_date,
        '20260607' AS yesterday,
        '20250513-20250607' AS date_range
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京二十二店' AS store_name
        UNION ALL SELECT '北京一百店'
        UNION ALL SELECT '北京新四十三店'

        --UNION ALL SELECT '北京新八十六店'

        -- SELECT '北京一百三十六店' AS store_name
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京四十五店' 

        -- UNION ALL SELECT '北京八十七店'
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0
              OR COUNT(DISTINCT shop_id) = 0
            THEN NULL
            ELSE ROUND(
                SUM(gross_profit_money)
                / COUNT(DISTINCT busi_date)
                / COUNT(DISTINCT shop_id),
                2
            )
        END AS avg_store_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,

    pay_quantity,
    pay_money,
    gross_profit_money,
    gross_profit_rate,

    avg_store_daily_gross_profit_money,

    total_cost,
    shop_cnt,
    dish_cnt,
    day_cnt

FROM total_agg;





with base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds between 20250513 and 20250607
      and replace(substr(create_time, 1, 10), '-', '') between '20250513' and '20250607'
      and dish_type_name1 = '鲜切牛肉'
      and store_name in ('北京二十二店','北京一百店','北京新四十三店')
      --and store_name in ('北京一百三十六店','北京八十二店','北京四十五店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

clean_data as (
    select *
    from base_data
    where case
        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '08:00:00'
         and substr(create_time, 12, 8) <  '14:00:00'
         and substr(cancle_time, 12, 8) >= '08:00:00'
         and substr(cancle_time, 12, 8) <  '14:00:00'
        then 1

        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '17:00:00'
         and substr(create_time, 12, 8) <  '23:00:00'
         and substr(cancle_time, 12, 8) >= '17:00:00'
         and substr(cancle_time, 12, 8) <  '23:00:00'
        then 1

        else 0
    end = 0
)

select
    count(*) as total_sell_out_cnt,

    sum(
        case
            when substr(create_time, 12, 8) >= '18:00:00'
             and substr(create_time, 12, 8) <  '21:00:00'
            then 1
            else 0
        end
    ) as peak_sell_out_cnt,

    round(
        sum(
            case
                when substr(create_time, 12, 8) >= '18:00:00'
                 and substr(create_time, 12, 8) <  '21:00:00'
                then 1
                else 0
            end
        ) * 1.0 / count(*),
        4
    ) as peak_sell_out_ratio
from clean_data
;









WITH base AS (
    SELECT
        create_time,
        cancle_time,
        REPLACE(SUBSTR(create_time, 12, 2), '-', '') AS create_hh
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260528
      --AND store_name = '北京四十五店'
      AND store_name IN ('北京一百店','北京新八十六店','北京新四十三店','北京二十二店')
      AND dish_type_name1 = '鲜切牛肉'
      AND create_time IS NOT NULL
      AND cancle_time IS NOT NULL

      -- 排除全天沽清：取消日期大于创建日期，或没有取消时间
      --AND TO_CHAR(cancle_time, 'yyyymmdd') = TO_CHAR(create_time, 'yyyymmdd')

      -- 排除沽清小于 1 分钟
      --AND DATEDIFF(cancle_time, create_time, 'mi') >= 1
),

hh_cnt AS (
    SELECT
        create_hh,
        COUNT(1) AS cnt
    FROM base
    GROUP BY create_hh
),

hh_calc AS (
    SELECT
        create_hh,
        cnt,
        SUM(cnt) OVER (
            ORDER BY create_hh
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_cnt,
        SUM(cnt) OVER () AS total_cnt
    FROM hh_cnt
)

SELECT
    create_hh,
    cnt AS data_cnt,
    cum_cnt,
    ROUND(cum_cnt / total_cnt * 100, 2) AS cum_ratio_pct
FROM hh_calc
ORDER BY create_hh;


with hh_cnt as (
    select
        replace(substr(create_time, 12, 2), '-', '') as create_hh,
        count(1) as cnt
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260528
      and store_name IN ('北京一百店','北京新四十三店','北京二十二店')
      and dish_type_name1 = '鲜切牛肉'
    group by
        replace(substr(create_time, 12, 2), '-', '')
),

hh_calc as (
    select
        create_hh,
        cnt,
        sum(cnt) over (
            order by create_hh
            rows between unbounded preceding and current row
        ) as cum_cnt,
        sum(cnt) over () as total_cnt
    from hh_cnt
)

select
    create_hh,
    cnt as data_cnt,
    cum_cnt,
    round(cum_cnt / total_cnt * 100, 2) as cum_ratio_pct
from hh_calc
order by create_hh;


WITH base AS (
    SELECT
        DATEADD(create_time, -8, 'hh') AS adj_create_time
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260528
      --AND store_name = '北京四十五店'
      AND store_name IN ('北京一百店','北京新四十三店','北京二十二店')
      AND dish_type_name1 = '鲜切牛肉'
      AND create_time IS NOT NULL
),

hh_cnt AS (
    SELECT
        CAST(REPLACE(SUBSTR(CAST(adj_create_time AS STRING), 12, 2), '-', '') AS BIGINT) AS create_hh,
        COUNT(1) AS cnt
    FROM base
    GROUP BY
        CAST(REPLACE(SUBSTR(CAST(adj_create_time AS STRING), 12, 2), '-', '') AS BIGINT)
),

hh_calc AS (
    SELECT
        create_hh,
        cnt,
        SUM(cnt) OVER (
            ORDER BY create_hh
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_cnt,
        SUM(cnt) OVER () AS total_cnt
    FROM hh_cnt
)

SELECT
    CASE
        WHEN create_hh + 8 < 24 THEN CONCAT(CAST(create_hh + 8 AS STRING), '点')
        ELSE CONCAT('次日', CAST(create_hh + 8 - 24 AS STRING), '点')
    END AS create_hh,
    cnt AS data_cnt,
    cum_cnt,
    ROUND(cum_cnt / total_cnt * 100, 2) AS cum_ratio_pct
FROM hh_calc
ORDER BY create_hh;






WITH org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216', '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

base_event AS (
    SELECT
        s.store_code,
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,
        DATEADD(s.create_time, -8, 'hh') AS local_create_time,
        CASE
            WHEN s.cancle_time IS NULL THEN NULL
            ELSE DATEADD(s.cancle_time, -8, 'hh')
        END AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20260528' AND '20260603'
      AND s.create_time IS NOT NULL
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) IN
      (          
          '49E73CB00FC64452000163E32A49200E',  -- 北京一百店
          '683D24F9C82DB5DB000163E32A492010',  -- 北京新四十三店
          '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
          'C133527B74000000A60000000016E000'   -- 北京二十二店 
        --   'E66F7658D00000008A0000000014B00C'
)),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        TO_CHAR(local_create_time, 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,
        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
    WHERE TO_CHAR(local_create_time, 'yyyymmdd') BETWEEN '20260528' AND '20260603'
),

sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY pos_store_id, dish_code, biz_date, grp_id
),

sellout_hour_detail AS (
    SELECT pos_store_id, store_name, biz_date, 0 AS hour_of_day, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 59   AND sellout_end_min >= 0
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 119  AND sellout_end_min >= 60
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 179  AND sellout_end_min >= 120
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 239  AND sellout_end_min >= 180
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 299  AND sellout_end_min >= 240
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 359  AND sellout_end_min >= 300
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 419  AND sellout_end_min >= 360
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 479  AND sellout_end_min >= 420
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 539  AND sellout_end_min >= 480
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 599  AND sellout_end_min >= 540
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 659 AND sellout_end_min >= 600
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 719 AND sellout_end_min >= 660
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 779 AND sellout_end_min >= 720
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 839 AND sellout_end_min >= 780
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 899 AND sellout_end_min >= 840
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 959 AND sellout_end_min >= 900
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1019 AND sellout_end_min >= 960
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1079 AND sellout_end_min >= 1020
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1139 AND sellout_end_min >= 1080
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1199 AND sellout_end_min >= 1140
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1259 AND sellout_end_min >= 1200
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1319 AND sellout_end_min >= 1260
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1379 AND sellout_end_min >= 1320
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1439 AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS sellout_cnt
    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        COALESCE(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
)

SELECT
    CONCAT(CAST(hour_of_day AS STRING), '点') AS `时间范围（小时）`,
    sellout_cnt AS `沽清数量（单店下日-菜-小时计数）`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE sellout_cnt / total_sellout_cnt * 100 END, 2) AS `时段占比`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE cumulative_sellout_cnt / total_sellout_cnt * 100 END, 2) AS `累计占比`
FROM ratio_result
ORDER BY hour_of_day;











select pos_store_id as shop_id,*
    from argo_2.dwd_jxc_store_material_base_df a
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    and exists (
        select material_code
        from argo_2.src_scm_material_configuration_item_df b
        where ds = max_pt('argo_2.src_scm_material_configuration_item_df') 
            and config_type = "LABEL"
            and config_value = "SHORT_SHELF"
            and dr = "N"
            and a.material_code = b.material_code
    )
    ;


select  range_value as 月份
        ,TO_DATE(concat(range_value, '01'), 'yyyymmdd') AS 月份日期
        ,channel AS 渠道
        ,activity_name AS 活动名称

        ,sum(coupon_num) AS 核销券数
        ,sum(pos_actual_bill_money) AS 账单实付金额
        ,sum(pos_origin_bill_money) AS 账单原始金额
        ,sum(hx_mbr_num) AS 核销用户数
        ,sum(hx_pos_num) AS 核销订单数
        ,sum(hx_new_mbr) AS 核销新客

        ,sum(ch_person_num_30days) AS 30天促活人数
        ,sum(ch_money_30days) AS 30天促活金额
        ,sum(ch_person_num_30_90days) AS 30_90天促活人数
        ,sum(ch_money_30_90days) AS 30_90天促活金额
        ,sum(ch_person_num_90_180days) AS 90_180天促活人数
        ,sum(ch_money_90_180days) AS 90_180天促活金额
        ,sum(ch_person_num_180days) AS 180天以上促活人数
        ,sum(ch_money_180days) AS 180天以上促活金额

        ,max(etl_time) AS 更新时间
        ,if(
            to_char(max(etl_time),'yyyymmdd') = to_char(CURRENT_DATE(),'yyyymmdd'),
            '已更新',
            '未更新'
         ) AS 是否更新

from uds.ads_mbr_tripartite_coupon_df
where ds = MAX_PT('uds.ads_mbr_tripartite_coupon_df')
  and range_type = '月维度'
  and range_value >= to_char(dateadd(CURRENT_DATE(), -3, 'yyyy'), 'yyyymm')
  and range_value <= to_char(CURRENT_DATE(), 'yyyymm')
  and activity_name is not null
  and trim(activity_name) <> ''
  and activity_name LIKE '%增长中心-品牌营销部-运营组%'
group by range_value
        ,channel
        ,activity_name
;


SELECT
 *
 FROM argo_2_dev.ads_mbr_tripartite_coupon_activity_df
 WHERE ds = '20260614' 
 AND range_value >= '20260601'
 --AND store_name LIKE '%北京八十三店%'
 --AND activity_detail LIKE '%餐%'
;


with activity_base as (
    select
        substr(range_value, 1, 6) as stat_month,          -- 统计月份，格式yyyymm
        to_date(concat(substr(range_value, 1, 6), '01'), 'yyyymmdd') as month_date, -- 月份日期
        activity_detail,                                  -- 活动明细
        channel,                                          -- 渠道
        range_value,                                      -- 活动日期，格式yyyymmdd
        store_code,                                       -- 门店编码
        coupon_num,                                       -- 核销券数
        pos_actual_bill_money,                            -- 账单实付金额
        hx_mbr_num,                                       -- 核销用户数
        hx_pos_num                                        -- 核销订单数
    from argo_2_dev.ads_mbr_tripartite_coupon_activity_df
    where ds = '20260602'
        and activity_name is not null
        and trim(activity_name) <> ''
),

activity_life_cycle as (
    select
        activity_detail,                                  -- 活动明细
        channel,                                          -- 渠道
        min(range_value) as activity_start_date,          -- 活动整体最早出现日期
        max(range_value) as activity_end_date,            -- 活动整体最晚出现日期
        count(distinct substr(range_value, 1, 6)) as active_months, -- 活动整体活跃月份数
        count(distinct range_value) as active_days        -- 活动整体活跃天数
    from activity_base
    group by
        activity_detail,
        channel
),

activity_month as (
    select
        stat_month,                                       -- 统计月份
        month_date,                                       -- 月份日期
        activity_detail,                                  -- 活动明细
        channel,                                          -- 渠道

        min(range_value) as month_start_date,             -- 该活动当月最早出现日期
        max(range_value) as month_end_date,               -- 该活动当月最晚出现日期
        count(distinct range_value) as month_active_days, -- 该活动当月活跃天数

        count(*) as row_cnt,                              -- 明细行数
        count(distinct store_code) as store_cnt,          -- 覆盖门店数
        sum(coupon_num) as coupon_num,                    -- 核销券数
        sum(pos_actual_bill_money) as pos_actual_bill_money, -- 账单实付金额
        sum(hx_mbr_num) as hx_mbr_num,                    -- 核销用户数
        sum(hx_pos_num) as hx_pos_num                     -- 核销订单数
    from activity_base
    group by
        stat_month,
        month_date,
        activity_detail,
        channel
)

select
    am.stat_month,                                        -- 统计月份
    am.month_date,                                        -- 月份日期
    am.activity_detail,                                   -- 活动明细
    am.channel,                                           -- 渠道

    lc.activity_start_date,                               -- 活动整体最早出现日期
    lc.activity_end_date,                                 -- 活动整体最晚出现日期
    lc.active_months,                                     -- 活动整体活跃月份数
    lc.active_days,                                       -- 活动整体活跃天数

    am.month_start_date,                                  -- 该活动当月最早出现日期
    am.month_end_date,                                    -- 该活动当月最晚出现日期
    am.month_active_days,                                 -- 该活动当月活跃天数

    am.row_cnt,                                           -- 明细行数
    am.store_cnt,                                         -- 覆盖门店数
    am.coupon_num,                                        -- 核销券数
    am.pos_actual_bill_money,                             -- 账单实付金额
    am.hx_mbr_num,                                        -- 核销用户数
    am.hx_pos_num                                         -- 核销订单数
from activity_month am
left join activity_life_cycle lc
    on am.activity_detail = lc.activity_detail
    and am.channel = lc.channel
order by
    am.stat_month,
    am.coupon_num desc
;

select
    activity_detail,                                  -- 活动明细
    channel,                                          -- 渠道

    min(range_value) as activity_start_date,          -- 活动最早出现日期
    max(range_value) as activity_end_date,            -- 活动最晚出现日期
    count(distinct substr(range_value, 1, 6)) as active_months, -- 活跃月份数
    count(distinct range_value) as active_days,       -- 活跃天数

    count(*) as row_cnt,                              -- 明细行数
    count(distinct store_code) as store_cnt,          -- 覆盖门店数
    sum(coupon_num) as coupon_num,                    -- 核销券数
    sum(pos_actual_bill_money) as pos_actual_bill_money, -- 账单实付金额
    sum(hx_mbr_num) as hx_mbr_num,                    -- 核销用户数
    sum(hx_pos_num) as hx_pos_num                     -- 核销订单数
from argo_2_dev.ads_mbr_tripartite_coupon_activity_df
where ds = '20260602'
    and activity_name is not null
    and trim(activity_name) <> ''
group by
    activity_detail,
    channel
order by
    coupon_num desc
;




select *
from 
(select range_type AS 日期维度
        ,TO_DATE(range_value,'yyyymmdd') AS 日期值
        ,range_value as ds
        ,channel AS 渠道
        ,etl_time as 更新时间
        ,if(to_char(etl_time,'yyyymmdd')=to_char(CURRENT_DATE(),'yyyymmdd'),'已更新','未更新')as 是否更新
        ,activity_name AS 活动名称
        ,store_code AS 门店code
        -- ,store_name AS 门店名称
        ,template_id AS 券模板ID
        ,cast (sell_price AS string) AS 售价_副本
        ,cast (origin_price AS string) AS 原价_副本
        ,sell_price AS 售价
        ,origin_price AS 原价
        ,coupon_num AS 核销券数
        ,pos_actual_bill_money AS 账单实付金额
        ,pos_origin_bill_money AS 账单原始金额
        ,hx_mbr_num AS 核销用户数
        ,hx_pos_num AS 核销订单数
        ,hx_new_mbr AS 核销新客
        ,ch_person_num_30days AS 30天促活人数
        ,ch_money_30days AS 30天促活金额
        ,ch_person_num_30_90days AS 30_90天促活人数
        ,ch_money_30_90days AS 30_90天促活金额
        ,ch_person_num_90_180days AS 90_180天促活人数
        ,ch_money_90_180days AS 90_180天促活金额
        ,ch_person_num_180days AS 180天以上促活人数
        ,ch_money_180days AS 180天以上促活金额
        ,busi_table_num_weight AS 营业桌数_权重
        ,table_num_assess_weight AS 营业桌数_考核__权重
        ,busi_table_cou_weight AS 营业桌数_锅底_权重
from uds.ads_mbr_tripartite_coupon_df
where ds=  MAX_PT('uds.ads_mbr_tripartite_coupon_df')
and range_type='天维度'
and range_value BETWEEN  '${begin_day1}' and '${end_day1}'
) t1 
left join 
(
 select    store_code 
         ,country_name AS 国家
        ,province_name AS 省份
        ,city_name AS 城市
        ,store_nickname AS 店铺别名
        ,store_no AS 店铺ID
         ,manager_id AS 门店经理id
        ,manager_name AS 门店经理名称
               ,store_city_name AS 门店名称中城市
         ,manager_region_id AS 管理大区经理ID
        ,manager_region_name AS 管理大区经理姓名
 from uds.ads_pub_grant_store_df   
 where ds=  MAX_PT('uds.ads_pub_grant_store_df')
) t2 
on t1.门店code=t2.store_code
left join 
(select store_name as 门店名称,store_code as 门店编码1 
from uds.ads_pub_golbal_store_basic_df
where ds = MAX_PT('uds.ads_pub_golbal_store_basic_df')) as t3 
on t1.门店code = t3.门店编码1
;



SELECT
  store_code,
  store_name,
  platform_id,
  platform_name,
  title,
  event_id,
  event_type,
  show_time,
  venue_capa,
  ticket_num,
  extra,
  venue_name,
  venue_addr,
  venue_province,
  venue_city,
  poi_id,
  actors,
  show_status,
  distance_km,
  ds
 FROM alg_prd.ods_algo_intelligence_characteristics_df
 WHERE ds = '20260601' 

 ;


SET odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS ads_algo_short_shelf_items_order_df_secondly (
    calc_date STRING COMMENT '计算日',
    store_code STRING COMMENT '门店编码',
    shop_id STRING COMMENT 'pos门店id',
    material_code STRING COMMENT '物料编码',

    city_name STRING COMMENT '城市',

    parent_category_id STRING COMMENT '一级分类编码',
    category_id STRING COMMENT '二级分类编码',
    spec_proportion STRING COMMENT '开货规格',

    is_weekend STRING COMMENT '是否周末(周末1，非周末0)',
    is_holiday STRING COMMENT '是否节假日(节假日1，非节假日0)',
    is_date_attribute STRING COMMENT '是否高峰(高峰1，低峰0)',

    -- 周边活动特征：shop_id + calc_date 粒度聚合后回填到物料样本
    event_count_1km BIGINT COMMENT '1km内预测日当天正在发生的活动数',
    event_count_3km BIGINT COMMENT '3km内预测日当天正在发生的活动数',
    event_count_5km BIGINT COMMENT '5km内预测日当天正在发生的活动数',
    event_count_10km BIGINT COMMENT '10km内预测日当天正在发生的活动数',

    sports_event_count BIGINT COMMENT '10km内预测日当天体育类活动数',
    expo_event_count BIGINT COMMENT '10km内预测日当天展会/展览类活动数',
    concert_event_count BIGINT COMMENT '10km内预测日当天演唱会/音乐会/音乐节/Livehouse类活动数',
    comedy_event_count BIGINT COMMENT '10km内预测日当天脱口秀/相声曲艺类活动数',
    theatre_event_count BIGINT COMMENT '10km内预测日当天话剧/音乐剧/戏曲/沉浸式演出类活动数',
    family_event_count BIGINT COMMENT '10km内预测日当天儿童亲子/亲子演出/马戏/杂技类活动数',
    dance_event_count BIGINT COMMENT '10km内预测日当天舞蹈舞剧/舞蹈芭蕾类活动数',
    performance_event_count BIGINT COMMENT '10km内预测日当天泛演出类活动数',
    local_life_event_count BIGINT COMMENT '10km内预测日当天本地生活类活动数',
    other_event_count BIGINT COMMENT '10km内预测日当天其他类活动数',

    max_ticket_num_nearby DOUBLE COMMENT '10km内预测日当天活动最大规模，优先ticket_num，其次venue_capa',
    sum_ticket_num_weighted_by_distance DOUBLE COMMENT '10km内预测日当天真实ticket_num或venue_capa按距离衰减加权和，不使用默认强度兜底',
    min_distance_to_event DOUBLE COMMENT '10km内预测日当天最近活动距离km',
    is_event_day BIGINT COMMENT '10km内预测日当天是否有活动',
    days_to_event_start BIGINT COMMENT '距离最近一个未来或当天活动开始的天数',
    days_since_event_end BIGINT COMMENT '距离最近一个已结束活动结束的天数',
    event_intensity_score_raw DOUBLE COMMENT '活动强度原始值，真实ticket_num或venue_capa优先，缺失时按活动类型默认强度兜底并按距离衰减',
    event_intensity_score DOUBLE COMMENT '活动强度log压缩值，LOG(1 + event_intensity_score_raw)，推荐入模',

    leading_time INT COMMENT '备货周期',
    day_diff INT COMMENT '非日配备货天数',
    sales_days BIGINT COMMENT '售卖天数',

    inventory_level STRING COMMENT '库存水位线',
    is_order_day STRING COMMENT '今日是否开货',
    is_short_sku DOUBLE COMMENT '是否短保品',
    is_thaw_time STRING COMMENT '是否解冻品',

    sell_num DOUBLE COMMENT 'T&T+1理论出库数量',
    sell_num_avg_today DOUBLE COMMENT 'T日高低峰参考均销量',
    sell_num_avg_tomorrow DOUBLE COMMENT 'T+1日高低峰参考均销量',
    sell_num_avg_after_tomorrow DOUBLE COMMENT 'T+2日高低峰参考均销量',
    sell_num_avg_yesterday DOUBLE COMMENT 'T-1日高低峰参考均销量',

    real_inventory DOUBLE COMMENT '实时库存',
    min_target_inventory DOUBLE COMMENT '最小目标库存',
    max_target_inventory DOUBLE COMMENT '最大目标库存',
    onthewaynum DOUBLE COMMENT '非日配目标库存/在途库存数值化',
    inventory_gap_to_min_target DOUBLE COMMENT '距离最小目标库存',
    inventory_days_by_avg_today DOUBLE COMMENT '按今日均销量能卖几天',

    safe_day INT COMMENT '安全天数',
    max_qty DOUBLE COMMENT '近30天最大日出库',

    -- 精简原始字段
    open_num_today DOUBLE COMMENT '昨日开货量',
    avg_hight_dailysales DOUBLE COMMENT '高峰日均销',
    avg_low_dailysales DOUBLE COMMENT '低峰日均销',
    high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
    low_hist_sales DOUBLE COMMENT '最近一个非节假日低峰销量',
    max_sales DOUBLE COMMENT '最近一个非节假日高低峰销量最大值',
    out_sale DOUBLE COMMENT '昨日销售出库',

    is_inventory_trust INT COMMENT '库存是否可信',
    inventory_y DOUBLE COMMENT '库存是否可信或最近7天是否有盘点',
    sales_inventory DOUBLE COMMENT '销售日期初库存',
    inventory_raw DOUBLE COMMENT '上游实时库存原始值',
    residue DOUBLE COMMENT '剩余库存',
    receive DOUBLE COMMENT '今日入库；需确认10点预测时点前是否可得',

    is_short_article_raw INT COMMENT '是否超短保品',
    fruit_order_type STRING COMMENT '冷藏、短保、早截单等订货类型',
    cutoff_flag INT COMMENT '早截单标志',
    spec_order_unit STRING COMMENT '大小单位/订货单位',
    base_unit_code STRING COMMENT '基本单位代码',
    unit_no STRING COMMENT '门店近期开货单位编码',
    moq DOUBLE COMMENT '最小起订量',

    -- 缺失标识
    recommend_list_missing_flag INT COMMENT '最近四天实际下单列表缺失标识',
    sale_out_list_missing_flag INT COMMENT '最近四天实际出库列表缺失标识',
    order_habit_missing_flag INT COMMENT '下单习惯类字段整体缺失标识',
    material_sale_missing_flag INT COMMENT '物料销售情况json缺失标识',
    spec_bom_missing_flag INT COMMENT '规格/BOM字段整体缺失标识',

    -- 近4天下单/出库衍生
    recent_order_mean_4d DOUBLE COMMENT '近4天实际下单均值',
    recent_order_max_4d DOUBLE COMMENT '近4天实际下单最大值',
    recent_order_std_4d DOUBLE COMMENT '近4天实际下单标准差',
    recent_order_nonzero_days_4d BIGINT COMMENT '近4天实际下单非零天数',
    recent_order_last1 DOUBLE COMMENT 'T-1实际下单量',
    recent_order_last_nonzero DOUBLE COMMENT '近4天最近一次非零实际下单量',

    recent_saleout_mean_4d DOUBLE COMMENT '近4天实际出库均值',
    recent_saleout_max_4d DOUBLE COMMENT '近4天实际出库最大值',
    recent_saleout_nonzero_days_4d BIGINT COMMENT '近4天实际出库非零天数',

    order_saleout_gap_4d DOUBLE COMMENT '近4天下单量减出库量',
    order_saleout_ratio_4d_clip DOUBLE COMMENT '近4天出库量/下单量，截尾到0-3',
    order_saleout_ratio_gt1_flag INT COMMENT '近4天出库量/下单量是否大于1',

    -- 订单习惯 / 物料销售
    order_prefer_qty_today_type DOUBLE COMMENT '按当天工作日/非工作日匹配的偏好下单数',
    order_real_rate_today_type DOUBLE COMMENT '按当天工作日/非工作日匹配的下单习惯占比',
    material_sale_avg_7 DOUBLE COMMENT '物料7日均销',
    material_sale_avg_14 DOUBLE COMMENT '物料14日均销',
    material_sale_7_to_14_ratio DOUBLE COMMENT '物料7日均销/14日均销',

    -- 销售能力
    high_low_sales_gap DOUBLE COMMENT '高峰日均销-低峰日均销',
    high_low_sales_ratio DOUBLE COMMENT '高峰日均销/低峰日均销',
    max_sales_to_low_sales DOUBLE COMMENT '最大历史销量/低峰日均销',
    max_sales_to_high_sales DOUBLE COMMENT '最大历史销量/高峰日均销',
    out_sale_to_high_sales DOUBLE COMMENT '昨日销售出库/高峰日均销',
    out_sale_to_low_sales DOUBLE COMMENT '昨日销售出库/低峰日均销',
    open_num_to_max_qty DOUBLE COMMENT '昨日开货量/近30天最大日出库',
    order_to_high_sales_ratio_4d DOUBLE COMMENT '近4天实际下单均值/高峰日均销',
    order_to_low_sales_ratio_4d DOUBLE COMMENT '近4天实际下单均值/低峰日均销',

    -- 库存可信度 / 供给压力
    inventory_trust_flag INT COMMENT '库存可信标识',
    recent_check_flag INT COMMENT '近期盘点或库存可信标识',
    sales_inventory_missing_flag INT COMMENT '销售日期初库存缺失标识',
    inventory_any_missing_flag INT COMMENT '库存相关字段任一缺失标识',
    sales_inventory_zero_real_positive_flag INT COMMENT '销售日期初库存为0但实时库存大于0标识',
    inventory_conflict_ratio_flag INT COMMENT '销售库存与实时库存差异比例异常标识',
    inventory_untrusted_flag INT COMMENT '库存不可信标识',
    supply_total_v2 DOUBLE COMMENT '真实库存+在途+今日入库合计',
    supply_to_avg_today DOUBLE COMMENT '供给合计/今日参考均销',
    ontheway_to_avg_today DOUBLE COMMENT '在途库存/今日参考均销',
    receive_to_avg_today DOUBLE COMMENT '今日入库/今日参考均销',
    ontheway_to_inventory DOUBLE COMMENT '在途库存/实时库存',

    -- 物料状态 / 规格单位
    new_material_flag_num INT COMMENT '新品标识数值化',
    is_short_article_final INT COMMENT '短保标识融合字段',
    order_unit_code STRING COMMENT '近期开货单位编码解析值',
    order_unit_weight_num DOUBLE COMMENT '近期开货单位换算比例',
    order_unit_to_avg_today DOUBLE COMMENT '近期开货单位换算比例/今日参考均销',
    moq_to_avg_today DOUBLE COMMENT 'MOQ/今日参考均销',
    moq_to_low_sales DOUBLE COMMENT 'MOQ/低峰日均销',
    moq_to_high_sales DOUBLE COMMENT 'MOQ/高峰日均销',

    calc_date_real_order_label DOUBLE COMMENT '实际下单量(label)',
    material_base_unit_code STRING COMMENT '基本单位编码',
    material_base_unit_name STRING COMMENT '基本单位'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='短保品订货量训练数据v1，补充周边活动分类特征和默认强度log特征'
);

SELECT
  calc_date,
  store_code,
  shop_id,
  material_code,
  city_name,
  parent_category_id,
  category_id,
  spec_proportion,
  is_weekend,
  is_holiday,
  is_date_attribute,
  event_count_1km,
  event_count_3km,
  event_count_5km,
  event_count_10km,
  sports_event_count,
  expo_event_count,
  concert_event_count,
  comedy_event_count,
  theatre_event_count,
  family_event_count,
  dance_event_count,
  performance_event_count,
  local_life_event_count,
  other_event_count,
  max_ticket_num_nearby,
  sum_ticket_num_weighted_by_distance,
  min_distance_to_event,
  is_event_day,
  days_to_event_start,
  days_since_event_end,
  event_intensity_score_raw,
  event_intensity_score,
  leading_time,
  day_diff,
  sales_days,
  inventory_level,
  is_order_day,
  is_short_sku,
  is_thaw_time,
  sell_num,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  real_inventory,
  min_target_inventory,
  max_target_inventory,
  onthewaynum,
  inventory_gap_to_min_target,
  inventory_days_by_avg_today,
  safe_day,
  max_qty,
  open_num_today,
  avg_hight_dailysales,
  avg_low_dailysales,
  high_hist_sales,
  low_hist_sales,
  max_sales,
  out_sale,
  is_inventory_trust,
  inventory_y,
  sales_inventory,
  inventory_raw,
  residue,
  receive,
  is_short_article_raw,
  fruit_order_type,
  cutoff_flag,
  spec_order_unit,
  base_unit_code,
  unit_no,
  moq,
  recommend_list_missing_flag,
  sale_out_list_missing_flag,
  order_habit_missing_flag,
  material_sale_missing_flag,
  spec_bom_missing_flag,
  recent_order_mean_4d,
  recent_order_max_4d,
  recent_order_std_4d,
  recent_order_nonzero_days_4d,
  recent_order_last1,
  recent_order_last_nonzero,
  recent_saleout_mean_4d,
  recent_saleout_max_4d,
  recent_saleout_nonzero_days_4d,
  order_saleout_gap_4d,
  order_saleout_ratio_4d_clip,
  order_saleout_ratio_gt1_flag,
  order_prefer_qty_today_type,
  order_real_rate_today_type,
  material_sale_avg_7,
  material_sale_avg_14,
  material_sale_7_to_14_ratio,
  high_low_sales_gap,
  high_low_sales_ratio,
  max_sales_to_low_sales,
  max_sales_to_high_sales,
  out_sale_to_high_sales,
  out_sale_to_low_sales,
  open_num_to_max_qty,
  order_to_high_sales_ratio_4d,
  order_to_low_sales_ratio_4d,
  inventory_trust_flag,
  recent_check_flag,
  sales_inventory_missing_flag,
  inventory_any_missing_flag,
  sales_inventory_zero_real_positive_flag,
  inventory_conflict_ratio_flag,
  inventory_untrusted_flag,
  supply_total_v2,
  supply_to_avg_today,
  ontheway_to_avg_today,
  receive_to_avg_today,
  ontheway_to_inventory,
  new_material_flag_num,
  is_short_article_final,
  order_unit_code,
  order_unit_weight_num,
  order_unit_to_avg_today,
  moq_to_avg_today,
  moq_to_low_sales,
  moq_to_high_sales,
  calc_date_real_order_label,
  material_base_unit_code,
  material_base_unit_name,
  ds
 FROM argo_2_dev.ads_algo_short_shelf_items_order_df_secondly
 WHERE ds = '2026052710' ;




SELECT
    ds,
    shop_id,
    material_code,
    change_type,
    change_time,
    busi_date,
    change_amount,
    extend_item_id
FROM udi.ods_chain_scm_material_change_record_df
WHERE ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
  AND shop_id = '6E23D9AA2DF07844000163E060B04000'
  AND material_code = '4765061'
  AND change_type = 'ADD_ORDER_GOODS'
  AND change_time >= TO_DATE('20260501', 'yyyymmdd')
  AND change_time <= TO_DATE('20260601', 'yyyymmdd')
ORDER BY change_time;



SELECT
    shop_id,
    shop_name,
    material_code,
    old_amount,
    change_amount,
    so_far_amount,
    so_far_real_qty,
    so_far_material_amount,
    new_amount,
    one_table_use,
    t_day_qty,
    t_bhts_qty,
    onthewaynum,
    calc_inventory,
    sales_inventory,
    theory_consume,
    lg,
    category_level2
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '${today}'
  AND shop_id = '6E23D9AA2DF07844000163E060B04000'
  AND material_code = '4765061';

SELECT
    shop_id,
    material_code,
    theory_stock,
    *
FROM argo_2.dwd_chain_scm_material_calc_df
WHERE ds = '20260529'
  AND shop_id = '6E23D9AA2DF07844000163E060B04000'
  AND material_code = '4765061';

-- 1. 查最终表当前分区
SELECT
    ds,
    shop_id,
    shop_name,
    material_code,
    calc_inventory,
    sales_inventory
FROM argo_2.dwd_small_start_inventory_df
WHERE shop_id = '6E23D9AA2DF07844000163E060B04000'
  AND ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
  AND material_code = '4765061'
ORDER BY ds DESC
LIMIT 10;


-- 2. 查上游 calc 表最近几个分区
SELECT
    ds,
    shop_id,
    material_code,
    theory_stock,
    last_inv_time,
    busi_date,
    in_qty,
    consume_qty,
    onthewaynum,
    theory_stock_without_ontheway,
    theory_stock2,
    theory_stock_2
FROM argo_2.dwd_chain_scm_material_calc_df
WHERE shop_id = '6E23D9AA2DF07844000163E060B04000'
AND ds >= 20260528
  AND material_code = '4765061'
ORDER BY ds DESC
LIMIT 10;


SELECT
    a.shop_id,
    a.shop_name,
    a.material_code,
    a.calc_inventory,
    a.sales_inventory,
    wy.material_code AS priority_material_code,
    br.material_code AS bom_material_code,
    CASE
        WHEN wy.material_code IS NOT NULL THEN '保留：该门店优先级物料'
        WHEN br.material_code IS NULL THEN '保留：无替换物料集'
        ELSE '置0：有替换物料集，但不是该门店优先级物料'
    END AS zero_reason
FROM argo_2.dwd_small_start_inventory_df a
LEFT JOIN (
    SELECT pos_store_id, material_code
    FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
    WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df_wastage_strategy')
      AND rn = 1
) wy
  ON wy.pos_store_id = a.shop_id
 AND wy.material_code = a.material_code
LEFT JOIN (
    SELECT material_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND material_group_id IS NOT NULL
      AND dr = 'N'
    GROUP BY material_code
) br
  ON a.material_code = br.material_code
WHERE a.ds = '${today}'
  AND a.shop_name LIKE '%深圳新十三店%'
  AND a.material_code = '4765061';



SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2.dwd_small_start_inventory_df
 WHERE ds = '20260530' 
AND shop_name LIKE '%深圳新十三店%'
AND material_code = '4765061'
 ;


SELECT
  shop_id,
  store_name,
  last_inv_time,
  material_code,
  busi_date,
  in_qty,
  consume_qty,
  onthewaynum,
  theory_stock_without_ontheway,
  theory_stock,
  ztqs_inv,
  theory_stock_2,
  ds
 FROM argo_2.dwd_chain_scm_material_calc_df
 WHERE ds = '20260530' 
AND store_name LIKE '%深圳新十三店%'
AND material_code = '4765061'
 ;



SELECT
  sap_code,
  short_name,
  customer_code,
  store_code,
  shopname,
  shopid,
  material_code,
  material_name,
  onthewaydate,
  onthewaynum,
  onthewayunitcode,
  onthewayunit,
  order_codes,
  open_bill_id,
  consignment_order_id,
  ds,
  hh
 FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
 WHERE ds = '20260529' 
 AND hh = '14'
 AND material_code = '4062673' 
 AND shopid = '473002287C245608000163E32A492029'
 ;



select
    material_code,
    material_unit_code,
    material_base_unit_code,
    material_base_unit_name,
    unit_molecule,
    unit_denominator,
    count(*) as cnt
from argo_2.dwd_jxc_scm_material_unit_base_df
where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
  and material_code = '4062673'
  and material_unit_code = 'KG'
group by
    material_code,
    material_unit_code,
    material_base_unit_code,
    material_base_unit_name,
    unit_molecule,
    unit_denominator
;
select
    material_code,
    material_unit_code,
    count(*) as cnt,
    count(distinct material_base_unit_name) as unit_name_cnt,
    concat_ws(',', collect_set(material_base_unit_name)) as unit_names
from argo_2.dwd_jxc_scm_material_unit_base_df
where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
  and material_code = '4062673'
  and material_unit_code = 'KG'
group by material_code, material_unit_code
having count(*) > 1
    or count(distinct material_base_unit_name) > 1
;

select
    ds,
    material_code,
    material_unit_code,
    material_base_unit_code,
    material_base_unit_name,
    unit_molecule,
    unit_denominator,
    count(*) as cnt
from argo_2.dwd_jxc_scm_material_unit_base_df
where  ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
AND material_code = '4062673'
  and material_unit_code = 'KG'
group by
    ds,
    material_code,
    material_unit_code,
    material_base_unit_code,
    material_base_unit_name,
    unit_molecule,
    unit_denominator
order by ds desc;


with table1 as (
    SELECT  a.create_time,
        b.create_time as create_time2,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,ce.receive_time    -- 收货时间
        ,ce.receiving_status
        ,ce.submit_receive_time
        ,if(ce.open_bill_id is not null,1,0) as 是否关联上
        ,a.order_status
        ,b.item_status
        ,b.order_code
        ,b.id
        ,(
		    CASE 
			WHEN ce.receiving_status = 1 THEN 1 
			WHEN a.order_storage_type = "FRCKH-ZGKC" AND ce.open_bill_status = "receipt" THEN 1
			WHEN a.order_storage_type <> "FRCKH-ZGKC" AND ce.consignment_order_item_status = "SIGN" THEN 1
			ELSE 0 END
	    ) as receiving_status_new --  = 1签收，0未签收
        ,a.order_storage_type
        ,ce.open_bill_status
        ,ce.consignment_order_item_status
        ,ce.open_bill_id  --采购单编号
        ,ce.consignment_order_id --交货单id
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,order_status
            ,order_storage_type
            ,create_time
        FROM udi.src_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        and order_status <> 'cancel'
    ) a 
    INNER JOIN (
        SELECT
             id  
            ,order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,line_no
            ,create_time
            ,gaia_product_code
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        and item_status <> 'cancel'
    ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
    ) c 
    ON a.customer_code = c.code
    left JOIN (
        select id,order_item_id,open_bill_id,consignment_order_id,receiving_status,receive_time,material_id,line_no,open_bill_status,unit_type_code,sku_id
                ,consignment_order_item_status,submit_receive_time
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} 
            AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
        AND b.sap_product_code = ce.material_id 
        and b.gaia_product_code = ce.sku_id
        AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    where 
        nvl(b.item_status,'') NOT IN ("cancel","reject")
        and nvl(a.order_storage_type,'') NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") -- 非大宗杂货订单
        and (
            (
                nvl(ce.open_bill_status,'') NOT IN ("cancel","reject") -- 直送收货单不等于取消
                and nvl(ce.consignment_order_item_status,'') NOT in ("CANCEL") -- 非直送收货单不等于取消
            ) 
            or
            (ce.open_bill_id is NULL )
        )
),
table2 as (
    SELECT * 
    from table1 
    where create_time<=TO_DATE(${todayhh}, 'yyyymmddhh') ---创建时间大于当前点的不管 !!!!!todayhh 为当前整点小时
        AND (
            (
                是否关联上 = 1 
                AND (
                    receiving_status_new = 0 
                    OR 
                    (
                        receiving_status_new = 1 AND submit_receive_time > TO_DATE(${todayhh}, 'yyyymmddhh') 
                        AND submit_receive_time IS NOT NULL
                    )
                )
            )
            OR
            (是否关联上 = 0 AND order_status = 'process' AND item_status IN ('ready', 'delivery', 'init'))
        ) --- 签收时间大于当前点的 当作在途
 ORDER BY create_time DESC
)
select *
from table2 d
left join (
    select *
    from argo_2.dwd_jxc_scm_material_unit_base_df
    where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
) e
on d.sap_product_code = e.material_code
and d.unit_no = e.material_unit_code
where d.sap_code = '1333'
  and d.sap_product_code = '4062673'
  and d.order_code in ('D260528066338', 'D260528070001');


select
    material_code,
    material_base_unit_code,
    count(distinct material_base_unit_name) as base_unit_name_cnt,
    concat_ws(',', collect_set(material_base_unit_name)) as base_unit_names,
    concat_ws(',', collect_set(material_unit_code)) as material_unit_codes,
    concat_ws(',', collect_set(material_unit_name)) as material_unit_names
from argo_2.dwd_jxc_scm_material_unit_base_df
where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
  and material_code = '4062673'
group by
    material_code,
    material_base_unit_code
having count(distinct material_base_unit_name) > 1;






SELECT
    a.id,
    d.stand_store_id,
    d.store_name,
    a.dish_code,
    a.dish_name,
    a.class1_name,
    a.class2_name,
    a.class3_name,
    a.reporting_time,
    a.shelf_time,
    a.approval_status
FROM udi.src_chain_scm_wf_dish_shelf_shop_df_reminder a
LEFT JOIN (
    SELECT DISTINCT foreign_key, store_name, stand_store_id
    FROM udi.src_chain_scm_wf_price_shelf_shop_df_reminder
    WHERE dr = '0'
      AND ds = '${bizdatehh}'
) d
  ON a.id = d.foreign_key
WHERE a.ds = '${bizdatehh}'
  AND a.dr = '0'
  AND d.stand_store_id IN ('108329','100959')
  AND (
      a.dish_code = '90010842'
      OR a.dish_name LIKE '%果蔬番茄%'
      OR a.dish_code IN ('1022073','1022074','1022075','1022076','1022077')
  )
  ;
SELECT
    a.id,
    d.stand_store_id,
    d.store_name,
    a.dish_code,
    a.dish_name,
    a.class1_name,
    a.class2_name,
    a.class3_name,
    a.reporting_time,
    a.shelf_time,
    a.approval_status
FROM udi.src_chain_scm_wf_dish_shelf_shop_df_reminder a
LEFT JOIN (
    SELECT DISTINCT
        foreign_key,
        store_name,
        stand_store_id
    FROM udi.src_chain_scm_wf_price_shelf_shop_df_reminder
    WHERE ds = '${bizdatehh}'
      --AND  dr = '0'
) d
  ON a.id = d.foreign_key
WHERE a.ds = '${bizdatehh}'
  --AND a.dr = '0'
  AND (
      a.dish_code = '90010842'
      OR a.dish_name LIKE '%果蔬番茄%'
  )
ORDER BY d.store_name, a.reporting_time DESC;

SELECT
    dish_updown_type,
    store_code,
    store_name,
    dish_code,
    dish_name,
    material_code,
    material_name,
    if_open,
    is_open_material,
    task_config_status,
    parent_category_name,
    category_name,
    re_name,
    mat_status
FROM alg_prd.ads_open_dish_off_di
WHERE ds = '2026052808'
  AND store_code IN ('108329','100959')
  AND dish_code = '90010842'
ORDER BY store_code, re_name, material_code;


SELECT
    ds,
    store_code,
    store_name,
    dish_code,
    dish_name,
    material_code,
    material_name,
    if_open,
    is_open_material,
    task_config_status,
    parent_category_name,
    category_name,
    re_name,
    mat_status
FROM alg_prd.ads_open_dish_off_di
WHERE ds IN ('${bizdatehh}_old', '${bizdatehh}')
  AND store_code IN ('100959','108329')
  AND dish_code = '90010842'
  AND material_code IN ('3030931','3031118','3030997','3031121')
ORDER BY ds, store_code, material_code;

SELECT
    ds,
    bom_relate_id,
    materia_relate_id,
    dish_unicode,
    material_code,
    material_name,
    standard_name,
    stock_usage,
    status,
    dr,
    updated_time
FROM udi.src_aidish_pro_bom_stock_consume_df
WHERE ds='20260526'
    --AND bom_relate_id = '7254C359E78F5B3F0000000011A24000'
  AND material_code IN ('3030931','3031118','3030997','3031121')
ORDER BY ds DESC, material_code, dish_unicode;

SELECT
    ds,
    pos_store_id,
    store_code,
    dish_code,
    bom_relate_id
FROM argo_2.dwd_bom_relate_view_df
WHERE ds>='2026052609'
 AND ds <='2026052809'
 AND dish_code = '90010842'
  AND pos_store_id IN (
      'EBFCD17F10000000EA0000000014B005',
      'C13353F688000000A60000000016E000'
  )
ORDER BY ds DESC;





WITH tb_fgd AS (
    SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
          ,stock_unit_code,stock_unit,dish_unicode,standard_relate_id,materia_relate_id,priority,re_name
    FROM (
        SELECT a.store_code,
               a.dish_code,
               b.material_code,
               b.material_name,
               b.standard_name,
               b.stock_usage,
               b.stock_unit_code,
               b.stock_unit,
               b.dish_unicode,
               b.standard_relate_id,
               b.materia_relate_id,
               b.priority,
               c.re_name,
               ROW_NUMBER() OVER(
                   PARTITION BY a.store_code,b.dish_unicode,b.material_code
                   ORDER BY CAST(b.stock_usage AS INT) DESC
               ) rn1
        FROM (
            SELECT pos_store_id AS store_code,
                   bom_relate_id,
                   dish_code
            FROM argo_2.dwd_bom_relate_view_df
            WHERE ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
              AND dish_code = '90010842'
              AND pos_store_id IN (
                  'EBFCD17F10000000EA0000000014B005',
                  'C13353F688000000A60000000016E000'
              )
        ) a
        INNER JOIN (
            SELECT bom_relate_id,materia_relate_id,material_code,material_name,standard_name,
                   standard_relate_id,stock_usage,stock_unit,stock_unit_code,dish_unicode,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df')
              AND status = 'Y'
              AND dr = 'N'
              AND material_code IN ('3030931','3031118','3030997','3031121')
        ) b
          ON a.bom_relate_id = b.bom_relate_id
        LEFT JOIN (
            SELECT bom_relate_id,
                   relate_id,
                   WM_CONCAT(DISTINCT ',', material_name) AS re_name
            FROM udi.src_ipms_pro_bom_material_df
            WHERE ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
              AND dr = 'N'
            GROUP BY bom_relate_id,relate_id
        ) c
          ON a.bom_relate_id = c.bom_relate_id
         AND b.materia_relate_id = c.relate_id
    )
    WHERE rn1 = 1
)
SELECT *
FROM tb_fgd
ORDER BY store_code, standard_name, material_code;




SELECT
    pos_store_id,
    store_name,
    dish_code,
    dish_name,
    material_code,
    material_name,
    if_open,
    dish_list,
    bom_list,
    re_name,
    parent_category_name,
    category_name,
    process_status_name,
    proces_type
FROM argo_2.dws_stagint_jxc_dish_off_detail_di
WHERE ds = '${bizdate}'
  AND pos_store_id IN (
      'EBFCD17F10000000EA0000000014B005',
      'C13353F688000000A60000000016E000'
  )
  AND (
      dish_code IN ('90010842', '1022074')
      OR dish_name LIKE '%果蔬番茄%'
      OR dish_name LIKE '%小锅%'
  );

  SELECT
    dish_code,
    dish_name,
    main_dish_flag,
    change_status,
    area_type,
    channel_code,
    ds
FROM alg_prd.src_aidish_pro_dish_bom_df
WHERE ds = MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
  AND channel_code = 'POS'
  AND change_status = 1
  AND area_type = '1'
  AND dish_code IN ('90010842', '1022074');




SELECT
  id,
  bom_relate_id,
  relate_id,
  materia_relate_id,
  material_code,
  material_name,
  standard_name,
  standard_relate_id,
  stock_usage,
  stock_unit,
  stock_unit_code,
  updated_name,
  updated_time,
  updated_code,
  dr,
  change_status,
  dish_unicode,
  status,
  channel_code,
  priority,
  ds
 FROM udi.src_aidish_pro_bom_stock_consume_df
 WHERE ds = '20260527' 
 AND materia_relate_id IN (
    '7254C359E98F5B3F0000000011A24000',
    '7254C359E98F5B3F0000000011A24001',
    '7254C359EA8F5B3F0000000011A24000'
)
 ;

SELECT
    ds,
    bom_relate_id,
    materia_relate_id,
    dish_unicode,
    material_code,
    material_name,
    stock_usage,
    stock_unit_code,
    status,
    dr
FROM udi.src_aidish_pro_bom_stock_consume_df
WHERE ds = '20260527'
AND bom_relate_id = '7254C359E78F5B3F0000000011A24000'
ORDER BY ds DESC
LIMIT 100;




SELECT
    pos_store_id,
    store_code,
    dish_code,
    bom_relate_id
FROM argo_2.dwd_bom_relate_view_df
WHERE ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
  AND dish_code = '90010842'
  AND store_code IN (
      -- 放天津区域小锅相关门店
      '100959','108329'
  )
;


SELECT
    bom_relate_id,
    taste_relate_id,
    bom_material_type,
    deduct_id,
    relate_id,
    dr,
    updated_time
FROM udi.src_ipms_pro_bom_material_df
WHERE ds = '${bizdate}'
  AND bom_relate_id IN ('7254C359E78F5B3F0000000011A24000')
ORDER BY updated_time DESC
;

SELECT
    materia_relate_id,
    bom_relate_id,
    dish_unicode,
    material_code,
    material_name,
    standard_name,
    stock_usage,
    stock_unit_code,
    stock_unit,
    status,
    dr
FROM udi.src_aidish_pro_bom_stock_consume_df
WHERE ds = '${bizdate}'
  AND materia_relate_id IN ('7254C359E78F5B3F0000000011A24000')
;

SELECT
    pos_store_id,
    store_code,
    material_code,
    dish_unicode,
    materia_relate_id,
    rn
FROM argo_2.dwd_material_relate_priority_df
WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df')
  AND dish_unicode = '1022074'
  AND pos_store_id IN ('EBFCD17F10000000EA0000000014B005','C13353F688000000A60000000016E000')
    AND materia_relate_id IN (
      '7254C359E98F5B3F0000000011A24000',
      '7254C359E98F5B3F0000000011A24001',
      '7254C359EA8F5B3F0000000011A24000'
  )
;






SELECT
  bom_relate_id,
  material_name,
  taste_relate_id,
  bom_material_type,
  deduct_id,
  relate_id,
  bom_relate_id_b,
  materia_relate_id,
  material_code,
  material_name_b,
  standard_name,
  standard_relate_id,
  stock_usage,
  stock_unit,
  stock_unit_code,
  dish_unicode,
  priority,
  ds
 FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
 WHERE ds = '2026052815' 
 
 
 
 ;

SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  ds,
  model
 FROM alg_prd.ads_forecast_dish_sale_evaluation_di
 WHERE ds = '20260529' 
 AND model = 'final' 
  AND store_code = '135097'
 AND dish_unicode IN (
'1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472',
'1003931','1016682','1016692','1017220','1009061','1020016','1017172','1015753',
'1015761','1014370','1014613','1010274','1014221','1014220','1004215','1019688',
'1019710','1016901','1016900','1016903','1016902','1017859','1017858','1003923',
'1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
'78526'
)
 ;




WITH org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

dynamic_dish AS (
    SELECT
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id) AS shop_id,
        t.store_code AS shop_code,
        MAX(COALESCE(m1.store_name, m2.store_name, t.store_name)) AS shop_name,

        t.dish_code,
        MAX(t.dish_name) AS dish_name,
        MAX(t.dish_unicode) AS dish_unicode,

        MAX(t.task_id) AS task_id,
        MAX(t.task_name) AS task_name,
        MAX(t.task_receive_time) AS task_receive_time,

        -- 动促菜品数量
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS sell_num,

        -- 原 SQL 里的 dish_num；如果你想保留“任务量/库存量”口径，可改成 inventory 或 sale_quantity
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS dish_num,

        -- 动促最终金额
        SUM(CAST(NVL(t.pay_money, 0) AS DOUBLE)) AS dynamic_promotion_price_money,

        -- 动促优惠金额
        SUM(CAST(NVL(t.avg_bill_discount_money, 0) AS DOUBLE)) AS dynamic_bill_discount_money
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di t
    LEFT JOIN org_mapping m1
        ON t.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON t.store_code = m2.store_old_code
    WHERE t.ds <= '20250607'
      AND t.ds >= '20250513'
      AND t.dish_code NOT IN (
          '90001866','90001871','90001872','90004293','90004294','90004875',
          '90004338','90005387','90001875','90007851','90007856','90008060',
          '90004292','90008018','90007409','90007424','90004669','90002013',
          '90002014','90009342','90009343','90007904','90007905','90008392',
          '90001868','90001870','90001874','90001873','90004495','90004499',
          '90004500','90004496','90004497','70001216'
      )
    GROUP BY
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id),
        t.store_code,
        t.dish_code
),

dish_result AS (
    SELECT
        ds,
        shop_id,
        shop_code,
        shop_name,
        dish_code,
        dish_name,
        dish_unicode,
        task_id,
        task_name,
        task_receive_time,
        dish_num,
        sell_num,
        dynamic_promotion_price_money,
        dynamic_bill_discount_money
    FROM dynamic_dish
),

store_result AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        COUNT(DISTINCT dish_code) AS promotion_dish_cnt,
        SUM(dish_num) AS total_dish_num,
        SUM(sell_num) AS total_sell_num,
        SUM(dynamic_promotion_price_money) AS store_promotion_price_money,
        SUM(dynamic_bill_discount_money) AS store_bill_discount_money
    FROM dish_result
    WHERE shop_id IN (
          '49E73CB00FC64452000163E32A49200E',  -- 北京一百店
          '683D24F9C82DB5DB000163E32A492010',  -- 北京新四十三店
          'C133527B74000000A60000000016E000'   -- 北京二十二店

          		  --'6C48433B70A98302000163E32A492048',  -- 北京新八十六店

		--   '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        --   '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        --   'E66F7658D00000008A0000000014B00C'  -- 北京四十五店

		--   '490EF19730741771000163E32A49203F'  -- 北京八十七店
    )
    GROUP BY
        ds,
        shop_id
),

daily_result AS (
    SELECT
        ds,
        COUNT(DISTINCT shop_id) AS promotion_shop_cnt,
        SUM(promotion_dish_cnt) AS promotion_dish_cnt_sum,
        SUM(total_dish_num) AS total_dish_num,
        SUM(total_sell_num) AS total_sell_num,
        ROUND(SUM(store_promotion_price_money), 2) AS total_promotion_price_money,
        ROUND(SUM(store_bill_discount_money), 2) AS total_bill_discount_money,

        CASE
            WHEN COUNT(DISTINCT shop_id) = 0 THEN NULL
            ELSE ROUND(
                SUM(store_promotion_price_money) / COUNT(DISTINCT shop_id),
                2
            )
        END AS daily_avg_store_promotion_price_money,

        CASE
            WHEN COUNT(DISTINCT shop_id) = 0 THEN NULL
            ELSE ROUND(
                SUM(store_bill_discount_money) / COUNT(DISTINCT shop_id),
                2
            )
        END AS daily_avg_store_bill_discount_money
    FROM store_result
    WHERE shop_id IS NOT NULL
    GROUP BY
        ds
)

SELECT
    MIN(ds) AS start_ds,
    MAX(ds) AS end_ds,
    CONCAT(MIN(ds), '-', MAX(ds)) AS date_range,

    -- 店天均促销金额 = 周期总促销金额 / 周期累计促销门店天数
    CASE
        WHEN SUM(promotion_shop_cnt) = 0 THEN NULL
        ELSE ROUND(
            SUM(total_promotion_price_money) / SUM(promotion_shop_cnt),
            2
        )
    END AS avg_store_daily_promotion_price_money,

    -- 店天均动促优惠金额 = 周期总优惠金额 / 周期累计促销门店天数
    CASE
        WHEN SUM(promotion_shop_cnt) = 0 THEN NULL
        ELSE ROUND(
            SUM(total_bill_discount_money) / SUM(promotion_shop_cnt),
            2
        )
    END AS avg_store_daily_bill_discount_money,

    COUNT(DISTINCT ds) AS day_cnt,
    SUM(promotion_shop_cnt) AS promotion_shop_day_cnt,
    SUM(promotion_dish_cnt_sum) AS promotion_dish_cnt_sum,
    SUM(total_dish_num) AS total_dish_num,
    SUM(total_sell_num) AS total_sell_num,

    ROUND(SUM(total_promotion_price_money), 2) AS total_promotion_price_money,
    ROUND(SUM(total_bill_discount_money), 2) AS total_bill_discount_money
FROM daily_result;







---  北京新五店 4063245 餐垫纸 外卖专用消耗品的高低峰日均开货量都是0 

SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2_dev.dwd_small_start_inventory_df
 WHERE ds = '2026052714' 
 AND shop_name = '北京新五店'
      AND material_code = '4063245'
      
 ;


SELECT
  store_code,
  data_time,
  busi_type,
  COUNT(*) AS cnt,
  SUM(income_tax) / 1000 AS income_tax
FROM argo_2.ads_trd_krywm_store_bill_details_df
WHERE ds >= '20260426'
  AND ds <= '20260526'
  AND income_tax > 0
  AND busi_type = '下饭菜'
  AND store_code IN (
    SELECT store_code,
            store_name,
            store_old_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id = '6D01A827BF01F674000163E32A492052'
  )
GROUP BY store_code, data_time, busi_type
ORDER BY data_time;

SELECT
  wm_store_name,
  store_name,
  store_code,
  busi_type
 FROM argo_2.ads_trd_krywm_store_bill_details_df
 WHERE ds >= '20260420' 
 group by store_code,store_name,wm_store_name,busi_type
 ;


SELECT
  data_id,
  adb_time,
  data_time,
  trade_id,
  kry_store_id,
  kry_store_name,
  trade_type,
  source_name,
  trade_status,
  trade_pay_status,
  create_time,
  pay_time,
  busi_date,
  time_region,
  pay_mode,
  trade_no,
  deliver_type,
  deliver_free,
  shop_actual_amount,
  cust_actual_pay,
  origin_amount,
  privileges_total,
  privileges_amount,
  shop_privilege_amount,
  service_privilege_amount,
  service_charge,
  etl_time,
  time_region_name,
  order_channel,
  ds
 FROM uds.ads_trd_krywm_bill_info_di
 WHERE ds = '20260526' 
 AND kry_store_name LIKE '%惠多港购物中心店%'
 ;

SELECT
  kry_id,
  kry_name,
  zjz_store_name,
  ts_store_code,
  ts_store_name,
  start_date,
  end_date,
  business_type,
  remark,
  etl_date,
  etl_time,
  ds
 FROM udi.ods_feishu_manual_zjz_join_ts_df
 WHERE ds = '20260526' 
 ;

SELECT
  data_id,
  plat_code,
  plat_name,
  store_name,
  city,
  delivery_dept_code,
  delivery_dept_name,
  store_type,
  take_out_type,
  manager_fmy_name,
  manager_region_id,
  manager_region_name,
  type,
  manager_city_id,
  manager_city_name,
  manager_comm_id,
  manager_comm_name,
  store_status,
  remark,
  ts_store_code,
  tax_rate,
  wm_counselor_code,
  wm_counselor_name
 FROM uds.ads_feishu_manual_pub_store_map_info_df
;



---------

with base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds between 20260513 and 20260607
      and replace(substr(create_time, 1, 10), '-', '') between '20260513' and '20260607'
      and dish_type_name1 != '鲜切牛肉'
      and store_name in ('北京二十二店','北京一百店','北京新四十三店')
      --and store_name in ('北京一百三十六店','北京八十二店','北京四十五店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

clean_data as (
    select *
    from base_data
    where case
        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '08:00:00'
         and substr(create_time, 12, 8) <  '14:00:00'
         and substr(cancle_time, 12, 8) >= '08:00:00'
         and substr(cancle_time, 12, 8) <  '14:00:00'
        then 1

        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '17:00:00'
         and substr(create_time, 12, 8) <  '23:00:00'
         and substr(cancle_time, 12, 8) >= '17:00:00'
         and substr(cancle_time, 12, 8) <  '23:00:00'
        then 1

        else 0
    end = 0
)

select
    count(*) as total_sell_out_cnt,

    sum(
        case
            when substr(create_time, 12, 8) >= '18:00:00'
             and substr(create_time, 12, 8) <  '21:00:00'
            then 1
            else 0
        end
    ) as peak_sell_out_cnt,

    round(
        sum(
            case
                when substr(create_time, 12, 8) >= '18:00:00'
                 and substr(create_time, 12, 8) <  '21:00:00'
                then 1
                else 0
            end
        ) * 1.0 / count(*),
        4
    ) as peak_sell_out_ratio
from clean_data
;



WITH daily_shop_consume AS (
  SELECT
    r.ds,
    SUBSTR(r.ds, 1, 6) AS consume_ms,
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code,
    SUM(ABS(r.change_amount)) AS consume_qty
  FROM udi.src_chain_scm_material_change_record_hi r
  WHERE r.ds BETWEEN '20260513' AND '20260607'
    -- 排除鲜切肉物料
    AND r.material_code != '1000538'
    AND r.change_type_name LIKE '%领用_员工餐%'
    AND r.shop_id IN (
        '49E73CB00FC64452000163E32A49200E',  -- 一百店
        '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
        'C133527B74000000A60000000016E000'   -- 二十二店

        -- '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
        -- '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        -- '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        -- 'E66F7658D00000008A0000000014B00C',  -- 北京四十五店
        -- '490EF19730741771000163E32A49203F'   -- 北京八十七店
    )
  GROUP BY
    r.ds,
    SUBSTR(r.ds, 1, 6),
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code
),

price AS (
  SELECT
    material_code,
    city_name,
    ms,
    city_avg_price
  FROM uds.ads_fin_materials_average_price_mi
  WHERE ms BETWEEN TO_CHAR(DATEADD(TO_DATE('20260513', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
               AND TO_CHAR(DATEADD(TO_DATE('20260607', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
    -- 价格表同样排除鲜切肉物料
    AND material_code != '1000538'
    AND city_name = '北京市'
),

daily_shop_amount AS (
  SELECT
    c.ds,
    c.consume_ms,
    p.ms AS price_ms,
    c.shop_id,
    c.shop_code,
    c.shop_name,
    c.material_code,
    c.material_name,
    c.material_unit,
    c.material_unit_code,
    c.consume_qty,
    p.city_avg_price,
    c.consume_qty * p.city_avg_price AS consume_amount
  FROM daily_shop_consume c
  LEFT JOIN price p
    ON c.material_code = p.material_code
   AND p.ms = TO_CHAR(
        DATEADD(TO_DATE(CONCAT(c.consume_ms, '01'), 'yyyymmdd'), -1, 'mm'),
        'yyyymm'
   )
),

total_stat AS (
  SELECT
    CONCAT('20260513', '-', '20260607') AS date_range,

    -- 总消耗数量：所有非鲜切肉物料数量直接汇总
    SUM(consume_qty) AS total_consume_qty,

    -- 总消耗金额：所有非鲜切肉物料金额汇总
    SUM(consume_amount) AS total_consume_amount,

    COUNT(DISTINCT ds) AS consume_days,
    COUNT(DISTINCT shop_id) AS shop_cnt,

    -- 统计参与计算的物料种类数
    COUNT(DISTINCT material_code) AS material_cnt,

    -- 没匹配到价格的物料金额会为空，这里补充监控
    COUNT(DISTINCT CASE WHEN city_avg_price IS NULL THEN material_code END) AS missing_price_material_cnt,
    SUM(CASE WHEN city_avg_price IS NULL THEN consume_qty ELSE 0 END) AS missing_price_consume_qty
  FROM daily_shop_amount
)

SELECT
  date_range,

  total_consume_qty,
  total_consume_amount,

  consume_days,
  shop_cnt,
  CASE
    WHEN consume_days > 0 AND shop_cnt > 0
      THEN ROUND(total_consume_amount / consume_days / shop_cnt, 2)
    ELSE 0
  END AS avg_consume_amount_per_shop_per_day
FROM total_stat;





WITH daily_shop_consume AS (
  SELECT
    r.ds,
    SUBSTR(r.ds, 1, 6) AS consume_ms,
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code,
    SUM(ABS(r.change_amount)) AS consume_qty
  FROM udi.src_chain_scm_material_change_record_hi r
  WHERE r.ds BETWEEN '20250513' AND '20250607'
    --AND r.ds NOT IN ('20250602','20250518','20250525','20250530','20250528')
    --AND r.ds <> '20250602'
    AND r.material_code != '1000538'
    AND r.change_type_name LIKE '%领用_员工餐%'
    AND r.shop_id IN (
        '49E73CB00FC64452000163E32A49200E',  -- 一百店
        '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
        'C133527B74000000A60000000016E000'   -- 二十二店

        	    -- --'6C48433B70A98302000163E32A492048',  -- 北京新八十六店

		--   '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        --   '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        --   'E66F7658D00000008A0000000014B00C'  -- 北京四十五店

		--   '490EF19730741771000163E32A49203F'  -- 北京八十七店
    )
  GROUP BY
    r.ds,
    SUBSTR(r.ds, 1, 6),
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code
),

price AS (
  SELECT
    material_code,
    city_name,
    ms,
    city_avg_price
  FROM uds.ads_fin_materials_average_price_mi
  WHERE ms BETWEEN TO_CHAR(DATEADD(TO_DATE('20250513', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
               AND TO_CHAR(DATEADD(TO_DATE('20250607', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
    AND material_code = '1000538'
    AND city_name = '北京市'
),

daily_shop_amount AS (
  SELECT
    c.ds,
    c.consume_ms,
    p.ms AS price_ms,
    c.shop_id,
    c.shop_code,
    c.shop_name,
    c.material_code,
    c.material_name,
    c.material_unit,
    c.material_unit_code,
    c.consume_qty,
    p.city_avg_price,
    c.consume_qty * p.city_avg_price AS consume_amount
  FROM daily_shop_consume c
  LEFT JOIN price p
    ON c.material_code = p.material_code
   AND p.ms = TO_CHAR( DATEADD(TO_DATE(CONCAT(c.consume_ms, '01'), 'yyyymmdd'), -1, 'mm'), 'yyyymm')
),

total_stat AS (
  SELECT
    CONCAT('20250513', '-', '20250607') AS date_range,
    material_code,
    material_name,
    material_unit,
    material_unit_code,
    SUM(consume_qty) AS total_consume_qty,
    SUM(consume_amount) AS total_consume_amount,
    COUNT(DISTINCT ds) AS consume_days,
    COUNT(DISTINCT shop_id) AS shop_cnt
  FROM daily_shop_amount
  GROUP BY
    material_code,
    material_name,
    material_unit,
    material_unit_code
)

SELECT
  date_range,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  total_consume_qty,
  total_consume_amount,
  consume_days,
  shop_cnt,
  CASE
    WHEN consume_days > 0 AND shop_cnt > 0
      THEN total_consume_amount / consume_days / shop_cnt
    ELSE 0
  END AS avg_consume_amount_per_shop_per_day
FROM total_stat
;
-- daily_stat AS (
--   SELECT
--     ds,
--     material_code,
--     material_name,
--     material_unit,
--     material_unit_code,
--     SUM(consume_qty) AS daily_consume_qty,
--     SUM(consume_amount) AS daily_consume_amount,
--     COUNT(DISTINCT shop_id) AS shop_cnt
--   FROM daily_shop_amount
--   GROUP BY
--     ds,
--     material_code,
--     material_name,
--     material_unit,
--     material_unit_code
-- )

-- SELECT
--   ds,
--   material_code,
--   material_name,
--   material_unit,
--   material_unit_code,
--   daily_consume_qty,
--   daily_consume_amount,
--   shop_cnt,
--   CASE
--     WHEN shop_cnt > 0
--       THEN daily_consume_amount / shop_cnt
--     ELSE 0
--   END AS avg_consume_amount_per_shop_per_day
-- FROM daily_stat
-- ORDER BY ds
-- ;






WITH date_scope AS (
    SELECT
        '20260424' AS start_date,
        '20260430' AS end_date,
        '20260430' AS yesterday,
        '20260424-20260430' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京二十二店' AS store_name
        UNION ALL SELECT '北京一百店'
        UNION ALL SELECT '北京新四十三店'

        --UNION ALL SELECT '北京新八十六店'

        -- SELECT '北京一百三十六店' AS store_name
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京四十五店' 

        -- UNION ALL SELECT '北京八十七店'
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
      AND dish_code IN (SELECT dish_code FROM dish_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
)
,

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0
              OR COUNT(DISTINCT shop_id) = 0
            THEN NULL
            ELSE ROUND(
                SUM(gross_profit_money)
                / COUNT(DISTINCT busi_date)
                / COUNT(DISTINCT shop_id),
                2
            )
        END AS avg_store_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量 / 销量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_store_daily_gross_profit_money, -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;






SELECT
  busi_date,
  store_code,
  store_name,
  city_code,
  city_name,
  dish_id,
  dish_name,
  dish_code,
  dish_unicode,
  dish_type_parent_name,
  dish_type_parent_code,
  dish_type_children_name,
  dish_type_children_code,
  dish_type,
  standard_id,
  standard_name,
  unit,
  dish_price,
  task_id,
  task_receive_time,
  task_name,
  task_price,
  discount_price,
  inventory,
  sale_quantity,
  ori_sale_money,
  task_sale_money,
  discount_sale_money,
  retreat_quantity,
  retreat_money,
  gift_quantity,
  gift_money,
  coupon_quantity,
  coupon_money,
  free_quantity,
  free_money,
  pay_quantity,
  pay_money,
  avg_bill_discount_money,
  ignore_money,
  gift_card_money,
  dish_discount_money,
  dish_discount_money_ft,
  shop_table_num,
  income_exp_promotion,
  income_exp_promotion_ft,
  income_exp_promotion_tax,
  income_exp_promotion_net,
  busi_table_cou,
  recommend_quantity,
  expire_quantity,
  dish_rate,
  sale_status,
  store_type,
  is_ontask,
  dr,
  etl_time,
  real_dish_quantity,
  complete_quantity,
  adjust_reason,
  status,
  store_status_name,
  type,
  ds
 FROM edw_prd.dwt_trd_dish_sale_task_shop_di
 WHERE ds = '20250518' ;

-- 更新表
WITH org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

dynamic_dish AS (
    SELECT
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id) AS shop_id,
        t.store_code AS shop_code,
        MAX(COALESCE(m1.store_name, m2.store_name, t.store_name)) AS shop_name,

        t.dish_code,
        MAX(t.dish_name) AS dish_name,
        MAX(t.dish_unicode) AS dish_unicode,

        MAX(t.task_id) AS task_id,
        MAX(t.task_name) AS task_name,
        MAX(t.task_receive_time) AS task_receive_time,

        -- 动促菜品数量
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS sell_num,

        -- 原 SQL 里的 dish_num；如果你想保留“任务量/库存量”口径，可改成 inventory 或 sale_quantity
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS dish_num,

        -- 动促最终金额
        SUM(CAST(NVL(t.pay_money, 0) AS DOUBLE)) AS dynamic_promotion_price_money
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di t
    LEFT JOIN org_mapping m1
        ON t.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON t.store_code = m2.store_old_code
    WHERE t.ds <= '20260430'
      AND t.ds >= '20260424'
      AND busi_date = ds
      AND t.dish_code IN (
          '90001866','90001871','90001872','90004293','90004294','90004875',
          '90004338','90005387','90001875','90007851','90007856','90008060',
          '90004292','90008018','90007409','90007424','90004669','90002013',
          '90002014','90009342','90009343','90007904','90007905','90008392',
          '90001868','90001870','90001874','90001873','90004495','90004499',
          '90004500','90004496','90004497','70001216'
      )
    GROUP BY
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id),
        t.store_code,
        t.dish_code
),

dish_result AS (
    SELECT
        ds,
        shop_id,
        shop_code,
        shop_name,
        dish_code,
        dish_name,
        dish_unicode,
        task_id,
        task_name,
        task_receive_time,
        dish_num,
        sell_num,
        dynamic_promotion_price_money
    FROM dynamic_dish
),

store_result AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        COUNT(DISTINCT dish_code) AS promotion_dish_cnt,
        SUM(dish_num) AS total_dish_num,
        SUM(sell_num) AS total_sell_num,
        SUM(dynamic_promotion_price_money) AS store_promotion_price_money
    FROM dish_result
    WHERE shop_id IN (
        --   '49E73CB00FC64452000163E32A49200E',  -- 北京一百店
        --   '683D24F9C82DB5DB000163E32A492010',  -- 北京新四十三店
		--   '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
        --   'C133527B74000000A60000000016E000'   -- 北京二十二店
		  '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
          '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
          'E66F7658D00000008A0000000014B00C',  -- 北京四十五店
		  '490EF19730741771000163E32A49203F'  -- 北京八十七店
    )
    GROUP BY
        ds,
        shop_id
),

daily_result AS (
    SELECT
        ds,
        COUNT(DISTINCT shop_id) AS promotion_shop_cnt,
        SUM(promotion_dish_cnt) AS promotion_dish_cnt_sum,
        SUM(total_dish_num) AS total_dish_num,
        SUM(total_sell_num) AS total_sell_num,
        ROUND(SUM(store_promotion_price_money), 2) AS total_promotion_price_money,

        CASE
            WHEN COUNT(DISTINCT shop_id) = 0 THEN NULL
            ELSE ROUND(
                SUM(store_promotion_price_money) / COUNT(DISTINCT shop_id),
                2
            )
        END AS daily_avg_store_promotion_price_money
    FROM store_result
    WHERE shop_id IS NOT NULL
    GROUP BY
        ds
)

SELECT
    MIN(ds) AS start_ds,
    MAX(ds) AS end_ds,
    CONCAT(MIN(ds), '-', MAX(ds)) AS date_range,

    -- 店天均促销金额 = 周期总促销金额 / 周期累计促销门店天数
    CASE
        WHEN SUM(promotion_shop_cnt) = 0 THEN NULL
        ELSE ROUND(
            SUM(total_promotion_price_money) / SUM(promotion_shop_cnt),
            2
        )
    END AS avg_store_daily_promotion_price_money,

    COUNT(DISTINCT ds) AS day_cnt,
    SUM(promotion_shop_cnt) AS promotion_shop_day_cnt,
    SUM(promotion_dish_cnt_sum) AS promotion_dish_cnt_sum,
    SUM(total_dish_num) AS total_dish_num,
    SUM(total_sell_num) AS total_sell_num,
    ROUND(SUM(total_promotion_price_money), 2) AS total_promotion_price_money
FROM daily_result;







WITH daily_shop_consume AS (
  SELECT
    r.ds,
    SUBSTR(r.ds, 1, 6) AS consume_ms,
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code,
    SUM(ABS(r.change_amount)) AS consume_qty
  FROM udi.src_chain_scm_material_change_record_hi r
  WHERE r.ds BETWEEN '20260525' AND '20260531'
    AND r.material_code = '1000538'
    AND r.change_type_name LIKE '%领用_员工餐%'
    AND r.shop_id IN (
    --    '49E73CB00FC64452000163E32A49200E',  -- 一百店
    --    '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
	--   'C133532EFC000000A60000000016E000',  -- 北京十一店
	--   '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
    --    'C133527B74000000A60000000016E000'   -- 二十二店
    '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
    'E66F7658D00000008A0000000014B00C',  -- 北京二十六店
    '45E66B47D4F7EC3C000163E06011D03D'  -- 北京八十二店
    )
  GROUP BY
    r.ds,
    SUBSTR(r.ds, 1, 6),
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code
),

price AS (
  SELECT
    material_code,
    city_name,
    ms,
    city_avg_price
  FROM uds.ads_fin_materials_average_price_mi
  WHERE ms BETWEEN TO_CHAR(DATEADD(TO_DATE('20260525', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
               AND TO_CHAR(DATEADD(TO_DATE('20260531', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
    AND material_code = '1000538'
    AND city_name = '北京市'
),

daily_shop_amount AS (
  SELECT
    c.ds,
    c.consume_ms,
    p.ms AS price_ms,
    c.shop_id,
    c.shop_code,
    c.shop_name,
    c.material_code,
    c.material_name,
    c.material_unit,
    c.material_unit_code,
    c.consume_qty,
    p.city_avg_price,
    c.consume_qty * p.city_avg_price AS consume_amount
  FROM daily_shop_consume c
  LEFT JOIN price p
    ON c.material_code = p.material_code
   AND p.ms = TO_CHAR( DATEADD(TO_DATE(CONCAT(c.consume_ms, '01'), 'yyyymmdd'), -1, 'mm'), 'yyyymm')
),

total_stat AS (
  SELECT
    CONCAT('20260525', '-', '20260531') AS date_range,
    material_code,
    material_name,
    material_unit,
    material_unit_code,
    SUM(consume_qty) AS total_consume_qty,
    SUM(consume_amount) AS total_consume_amount,
    COUNT(DISTINCT ds) AS consume_days,
    COUNT(DISTINCT shop_id) AS shop_cnt
  FROM daily_shop_amount
  GROUP BY
    material_code,
    material_name,
    material_unit,
    material_unit_code
)

SELECT
  date_range,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  total_consume_qty,
  total_consume_amount,
  consume_days,
  shop_cnt,
  CASE
    WHEN consume_days > 0 AND shop_cnt > 0
      THEN total_consume_amount / consume_days
    ELSE 0
  END AS avg_consume_amount_per_shop_per_day
FROM total_stat
;




--周期
WITH dynamic_dish AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        dynamic_start_time,
        dynamic_end_time,
        SUM(CAST(NVL(sell_num, 0) AS DOUBLE)) AS sell_num,
        SUM(CAST(NVL(dish_num, 0) AS DOUBLE)) AS dish_num
    FROM udi.src_chain_scm_stock_task_dynamic_record_df
    WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE('20260524', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND '20260524'
      AND REPLACE(SUBSTR(dynamic_start_time, 1, 10), '-', '') = ds
      AND shop_id IN (
    '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
    'E66F7658D00000008A0000000014B00C',  -- 北京二十六店
    '45E66B47D4F7EC3C000163E06011D03D'  -- 北京八十二店
      )
      AND dish_code IN (
          '90001866','90001871','90001872','90004293','90004294','90004875',
          '90004338','90005387','90001875','90007851','90007856','90008060',
          '90004292','90008018','90007409','90007424','90004669','90002013',
          '90002014','90009342','90009343','90007904','90007905','90008392',
          '90001868','90001870','90001874','90001873','90004495','90004499',
          '90004500','90004496','90004497','70001216'
      )
    GROUP BY
        ds,
        shop_id,
        dish_code,
        dynamic_start_time,
        dynamic_end_time
),

dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_unicode,
        dish_code,
        ds
    FROM cmdm.dim_itm_dish
	WHERE ds >= TO_CHAR(DATEADD(TO_DATE('20260524', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND ds <= '20260524'
      AND dish_unicode IS NOT NULL
),

dish_promotion AS (
    SELECT
        o.ds,
        o.pos_store_id AS shop_id,
        o.dish_code,
        d.dish_unicode,
        dd.dynamic_start_time,
        dd.dynamic_end_time,
        MAX(CAST(NVL(o.actual_price, 0) AS DOUBLE)) AS actual_price
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN dynamic_dish dd
      ON o.ds = dd.ds
     AND o.pos_store_id = dd.shop_id
     AND o.dish_code = dd.dish_code
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) >= dd.dynamic_start_time
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) < dd.dynamic_end_time
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('20260524', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND o.ds <= '20260524'
      AND NVL(o.dish_abnormal_status, '') NOT IN ('retreat', 'freeCharge', 'gift')
      AND o.dish_code IN ('90001866','90001871','90001872','90004293','90004294','90004875',
        '90004338','90005387','90001875','90007851','90007856','90008060','90004292',
        '90008018','90007409','90007424','90004669','90002013','90002014','90009342',
        '90009343','90007904','90007905','90008392','90001868','90001870','90001874',
        '90001873','90004495','90004499','90004500','90004496','90004497','70001216')
    GROUP BY
        o.ds,
        o.pos_store_id,
        o.dish_code,
        d.dish_unicode,
        dd.dynamic_start_time,
        dd.dynamic_end_time
),

dish_result AS (
    SELECT
        dd.ds,
        dd.shop_id,
        dd.shop_name,
        dd.shop_code,
        dd.dish_code,
        dd.dish_name,
        dd.dynamic_start_time,
        dd.dynamic_end_time,
        dd.dish_num,
        dd.sell_num,
        p.dish_unicode,
        COALESCE(p.actual_price, 0) AS actual_price,
        COALESCE(p.actual_price, 0) * 0.69 AS promotion_price,
        COALESCE(dd.sell_num, 0) * COALESCE(p.actual_price, 0) * 0.69 AS dynamic_promotion_price_money
    FROM dynamic_dish dd
    LEFT JOIN dish_promotion p
      ON dd.ds = p.ds
     AND dd.shop_id = p.shop_id
     AND dd.dish_code = p.dish_code
     AND dd.dynamic_start_time = p.dynamic_start_time
     AND dd.dynamic_end_time = p.dynamic_end_time
),

store_result AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        COUNT(DISTINCT dish_code) AS promotion_dish_cnt,
        SUM(dish_num) AS total_dish_num,
        SUM(sell_num) AS total_sell_num,
        SUM(dynamic_promotion_price_money) AS store_promotion_price_money
    FROM dish_result
    GROUP BY
        ds,
        shop_id
)

SELECT
    ds,
    COUNT(DISTINCT shop_id) AS promotion_shop_cnt,
    SUM(promotion_dish_cnt) AS promotion_dish_cnt_sum,
    SUM(total_dish_num) AS total_dish_num,
    SUM(total_sell_num) AS total_sell_num,
    ROUND(SUM(store_promotion_price_money), 2) AS total_promotion_price_money
FROM store_result
GROUP BY
    ds
ORDER BY
    ds;

SELECT
  store_code,
  store_name,
  pos_store_id,
  biz_date,
  scheme_code,
  scheme_name,
  peak_day_type,
  forecast_raw_total_kg,
  part_raw_unconstrained_kg,
  part_raw_constrained_kg,
  part_corr_constrained_kg,
  part_corr_constrained_kg_1,
  part_corr_constrained_kg_2,
  sellout_risk_score,
  sellout_factor,
  main_total_kg,
  other_total_kg,
  total_constrained_kg,
  delivery_ratio_1,
  delivery_ratio_2,
  tender_delta_kg,
  fat_delta_kg,
  dragon_delta_kg,
  total_cap_kg,
  total_corr_cap_kg,
  qty_1_kg,
  qty_2_kg,
  scheme_cap_gap_kg,
  is_main_capped,
  is_other_capped,
  material_base_unit_code,
  etl_time,
  ds
 FROM argo_2.ads_beef_order_plan_di
 WHERE ds = '20260708' 
;




WITH date_scope AS (
    SELECT
        '20250424' AS start_date,
        '20250430' AS end_date,
        '20260430' AS yesterday,
        '20250424-20250430' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京二十二店' AS store_name
        UNION ALL SELECT '北京一百店'
        UNION ALL SELECT '北京新四十三店'
        -- SELECT '北京一百三十六店' AS store_name
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京四十五店' 
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
      AND dish_code IN (SELECT dish_code FROM dish_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0
              OR COUNT(DISTINCT shop_id) = 0
            THEN NULL
            ELSE ROUND(
                SUM(gross_profit_money)
                / COUNT(DISTINCT busi_date)
                / COUNT(DISTINCT shop_id),
                2
            )
        END AS avg_store_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量 / 销量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_store_daily_gross_profit_money, -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;






WITH date_scope AS (
    SELECT
        '20260424' AS start_date,
        '20260430' AS end_date,
        '20260430' AS yesterday,
        '20260424-20260430' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京一百三十六店' AS store_name
        UNION ALL SELECT '北京八十二店'
        UNION ALL SELECT '北京四十五店'   
        -- SELECT '北京二十二店' AS store_name
        -- UNION ALL SELECT '北京一百店'
        -- UNION ALL SELECT '北京新四十三店' 
        -- UNION ALL SELECT '北京六十三店'     
        -- UNION ALL SELECT '北京八十九店' 
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
      AND dish_code IN (SELECT dish_code FROM dish_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
    --   AND shop_id IN (
	-- 	  '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
    --       'E66F7658D00000008A0000000014B00C',  -- 北京八十二店
    --       'E66F7658D00000008A0000000014B00C'  -- 北京四十五店
    --   )
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 所有门店日均毛利额 = 总毛利额 / 日期天数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / COUNT(DISTINCT busi_date), 2)
        END AS avg_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量 / 销量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_daily_gross_profit_money, -- 所有门店日均毛利额

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;





WITH date_scope AS (
    SELECT
        '20260518' AS start_date,
        '20260524' AS end_date
),

org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

store_scope AS (
    SELECT '北京二十二店' AS store_name
    UNION ALL
    SELECT '北京一百店'
    UNION ALL
    SELECT '北京新四十三店'
),

-- 目标门店
store_base AS (
    SELECT DISTINCT
        pos_store_id,
        store_code,
        store_old_code,
        store_name
    FROM org_mapping_dedup
    WHERE store_name IN (SELECT store_name FROM store_scope)
      AND pos_store_id IS NOT NULL
),

-- 日历星期表
-- 覆盖统计期，以及统计期首日往前 28 天的历史窗口
calendar_weekday_hist AS (
    SELECT
        biz_date,
        week_day
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(
                DATEADD(
                    TO_DATE((SELECT start_date FROM date_scope), 'yyyymmdd'),
                    -28,
                    'dd'
                ),
                'yyyymmdd'
              )
          AND TO_CHAR(use_date, 'yyyymmdd') <= (SELECT end_date FROM date_scope)
    ) t
    WHERE rn = 1
),

-- 菜品部位映射规则
beef_dish_part_map_rule AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        CAST(is_active AS BIGINT) AS is_active,
        rule_version
    FROM (
        -- explicit：明确部位（含三拼）
        SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004293','1009060','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004294','1009059','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- substitute：可替代主部位
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1009061','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1020016','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014370','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1010274','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014220','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009342','1019688','现煎鲜牛肉饼汉堡','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009343','1019710','现煎鲜牛肉饼汉堡儿童餐','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016901','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016900','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016903','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016902','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017859','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017858','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- other：其他部位
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','70001216','78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- 十一店特例：孜然鲜切牛肉、沙姜鲜切牛肉使用匙柄部位
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),

-- 黄卡有的走黄卡逻辑
beef_fixed_weight_rule AS (
    SELECT
        dish_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90001866',100
        UNION ALL SELECT '90001871',100
        UNION ALL SELECT '90001872',100
        UNION ALL SELECT '90004293',100
        UNION ALL SELECT '90004294',100
        UNION ALL SELECT '90007851',100
        UNION ALL SELECT '90007856',100
        UNION ALL SELECT '90008060',100
        UNION ALL SELECT '90004292',100
        UNION ALL SELECT '90008018',100
        UNION ALL SELECT '90007409',100
        UNION ALL SELECT '90007424',100
        UNION ALL SELECT '90004669',80
        UNION ALL SELECT '90001868',100
        UNION ALL SELECT '90001870',100
        UNION ALL SELECT '90001874',80
        UNION ALL SELECT '90001873',80
        UNION ALL SELECT '90004495',80
        UNION ALL SELECT '90004499',100
        UNION ALL SELECT '90004500',100
        UNION ALL SELECT '90004496',80
        UNION ALL SELECT '90004497',80
        UNION ALL SELECT '70001216',80
    ) t(dish_code, beef_gram_per_serving)
),

-- 三拼四拼走黄卡逻辑
beef_part_weight_override_rule AS (
    SELECT
        dish_code,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90004875','吊龙',50
        UNION ALL SELECT '90004875','肥胼',50
        UNION ALL SELECT '90004875','嫩肉',50
        UNION ALL SELECT '90004338','吊龙',70
        UNION ALL SELECT '90004338','肥胼',70
        UNION ALL SELECT '90004338','嫩肉',70
        UNION ALL SELECT '90005387','吊龙',55
        UNION ALL SELECT '90005387','肥胼',55
        UNION ALL SELECT '90005387','嫩肉',100
        UNION ALL SELECT '90001875','吊龙',50
        UNION ALL SELECT '90001875','肥胼',50
        UNION ALL SELECT '90001875','嫩肉',50
        UNION ALL SELECT '90001875','匙肉',50
    ) t(dish_code, part_code, beef_gram_per_serving)
),

-- 黄卡没有的走 BOM 逻辑
beef_bom_weight_rule_raw AS (
    SELECT
        CAST(dish_unicode AS STRING) AS dish_unicode,
        CAST(stock_usage AS DOUBLE) * 1000 AS beef_gram_per_serving,
        priority,
        ds,
        ROW_NUMBER() OVER (
            PARTITION BY CAST(dish_unicode AS STRING)
            ORDER BY CAST(priority AS BIGINT) ASC, ds DESC
        ) AS rn
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND material_code = '1000538'
      AND CAST(dish_unicode AS STRING) IN (
          '1014221','1014220',
          '1004215',
          '1019688',
          '1019710',
          '1016901','1016900',
          '1016903','1016902',
          '1017859','1017858'
      )
      AND stock_usage IS NOT NULL
),

beef_bom_weight_rule AS (
    SELECT
        dish_unicode,
        beef_gram_per_serving
    FROM beef_bom_weight_rule_raw
    WHERE rn = 1
),

beef_dish_part_rule AS (
    SELECT
        u.store_code,
        u.dish_code,
        u.dish_unicode,
        u.dish_name,
        u.part_class,
        u.part_code,
        CAST(
            COALESCE(
                o.beef_gram_per_serving,
                f.beef_gram_per_serving,
                b.beef_gram_per_serving
            ) AS DOUBLE
        ) AS beef_gram_per_serving,
        u.effective_start_date,
        u.effective_end_date,
        u.is_active,
        u.rule_version,
        GETDATE() AS etl_time
    FROM beef_dish_part_map_rule u
    LEFT JOIN beef_part_weight_override_rule o
      ON u.dish_code = o.dish_code
     AND u.part_code = o.part_code
    LEFT JOIN beef_fixed_weight_rule f
      ON u.dish_code = f.dish_code
    LEFT JOIN beef_bom_weight_rule b
      ON u.dish_unicode = b.dish_unicode
),

rule_active_for_stat AS (
    SELECT
        r.store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        CAST(r.beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        r.effective_start_date,
        r.effective_end_date,
        r.rule_version
    FROM beef_dish_part_rule r
    WHERE r.is_active = 1
      AND r.effective_start_date <= (SELECT end_date FROM date_scope)
      AND r.effective_end_date >= (SELECT start_date FROM date_scope)
),

rule_dish_code_map_for_stat AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,

        CASE
            WHEN MAX(CASE WHEN part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                THEN 'explicit'
            ELSE 'other'
        END AS part_class,

        effective_start_date,
        effective_end_date
    FROM rule_active_for_stat
    GROUP BY
        store_code,
        dish_code,
        dish_unicode,
        effective_start_date,
        effective_end_date
),

target_dish_rule AS (
    SELECT
        dish_code,
        MAX(dish_name) AS dish_name
    FROM rule_dish_code_map_for_stat
    GROUP BY
        dish_code
),

-- 统计期日期及星期几
stat_calendar AS (
    SELECT
        biz_date,
        week_day
    FROM calendar_weekday_hist
    WHERE biz_date BETWEEN (SELECT start_date FROM date_scope)
                       AND (SELECT end_date FROM date_scope)
),

dish_basedata_hist AS (
    SELECT
        a.ds,
        a.pos_store_id,
        a.dish_unicode,
        SUM(NVL(b.sale_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            d.biz_date AS ds,
            dim.pos_store_id,
            dim.dish_unicode,
            dim.mdm_dish_id
        FROM calendar_weekday_hist d
        JOIN cmdm.dim_itm_dish dim
          ON dim.ds = d.biz_date
        WHERE d.biz_date >= TO_CHAR(
                DATEADD(
                    TO_DATE((SELECT start_date FROM date_scope), 'yyyymmdd'),
                    -28,
                    'dd'
                ),
                'yyyymmdd'
              )
          AND d.biz_date <= (SELECT end_date FROM date_scope)
          AND dim.dish_type IN ('1','2')
          AND dim.is_delete = 'N'
          AND dim.dish_unicode IS NOT NULL
    ) a
    LEFT JOIN (
        SELECT
            ds,
            dish_connect_stan_id,
            CAST(SUM(sale_quantity) AS BIGINT) AS sale_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= TO_CHAR(
                DATEADD(
                    TO_DATE((SELECT start_date FROM date_scope), 'yyyymmdd'),
                    -28,
                    'dd'
                ),
                'yyyymmdd'
              )
          AND ds <= (SELECT end_date FROM date_scope)
        GROUP BY
            ds,
            dish_connect_stan_id
    ) b
      ON a.ds = b.ds
     AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.ds,
        a.pos_store_id,
        a.dish_unicode
),

-- 其次，生成门店-菜品-统计日真实经营白名单, 历史销量数据来自 dish_basedata_hist,历史销量通过 dish_unicode 关联规则表，最终回落到 dish_code 粒度,同时按 d.biz_date 判断规则当天是否有效，避免区间规则交集带来的跨日规则污染
dish_recent_sale_weekday_whitelist AS (
    SELECT
        d.biz_date AS stat_biz_date,
        b.pos_store_id,
        r.dish_code,
        MAX(r.dish_name) AS dish_name,
        d.week_day,

        CASE
            WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                THEN 'explicit'
            ELSE 'other'
        END AS part_class,

        COUNT(DISTINCT CASE
            WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
            THEN b.ds
            ELSE NULL
        END) AS sale_days,

        SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM stat_calendar d
    JOIN calendar_weekday_hist c
      ON c.week_day = d.week_day
     AND c.biz_date < d.biz_date
     AND c.biz_date >= TO_CHAR(
            DATEADD(TO_DATE(d.biz_date, 'yyyymmdd'), -28, 'dd'),
            'yyyymmdd'
         )
    JOIN dish_basedata_hist b
      ON b.ds = c.biz_date
    JOIN rule_dish_code_map_for_stat r
      ON b.dish_unicode = r.dish_unicode
     AND r.effective_start_date <= d.biz_date
     AND r.effective_end_date >= d.biz_date
    JOIN store_base sb
      ON b.pos_store_id = sb.pos_store_id
    WHERE b.dish_unicode IS NOT NULL
      AND (
            r.store_code = '*'
            OR r.store_code = sb.store_code
            OR r.store_code = sb.store_old_code
          )
    GROUP BY
        d.biz_date,
        b.pos_store_id,
        r.dish_code,
        d.week_day
    HAVING
        (
            CASE
                WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                    THEN 'explicit'
                ELSE 'other'
            END IN ('explicit', 'substitute')
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 2
        )
        OR
        (
            CASE
                WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                    THEN 'explicit'
                ELSE 'other'
            END = 'other'
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 3
        )
),

-- 原始沽清事件
base_event AS (
    SELECT
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        MAX(t.dish_name) AS dish_name,
        TO_CHAR(s.create_time, 'yyyymmdd') AS biz_date,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
        ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
        ON s.store_code = m2.store_old_code
    JOIN target_dish_rule t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN (SELECT start_date FROM date_scope)
                   AND (SELECT end_date FROM date_scope)
      AND s.create_time IS NOT NULL
      AND TO_CHAR(s.create_time, 'yyyymmdd')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND COALESCE(m1.store_name, m2.store_name) IN (SELECT store_name FROM store_scope)
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) IS NOT NULL
    GROUP BY
        COALESCE(m1.pos_store_id, m2.pos_store_id),
        COALESCE(m1.store_name, m2.store_name),
        s.dish_code,
        TO_CHAR(s.create_time, 'yyyymmdd'),
        s.create_time,
        s.cancle_time
),

-- 沽清事件转分钟区间
sellout_event_valid AS (
    SELECT
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,

        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,

        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
),

-- 清洗异常时间
sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

-- 标记同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

-- 生成沽清区间分组
sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

-- 合并同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_window AS (
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_code,
        biz_date,
        grp_id
),

-- 当天销量兜底,统计期当天有实际销量的门店-日期-菜品，也认为是真实经营
current_day_sale_fallback AS (
    SELECT
        b.pos_store_id,
        sb.store_name,
        b.ds AS biz_date,
        r.dish_code,
        MAX(r.dish_name) AS dish_name
    FROM dish_basedata_hist b
    JOIN store_base sb
      ON b.pos_store_id = sb.pos_store_id
    JOIN rule_dish_code_map_for_stat r
      ON b.dish_unicode = r.dish_unicode
     AND r.effective_start_date <= b.ds
     AND r.effective_end_date >= b.ds
    WHERE b.ds BETWEEN (SELECT start_date FROM date_scope)
                   AND (SELECT end_date FROM date_scope)
      AND CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
      AND (
            r.store_code = '*'
            OR r.store_code = sb.store_code
            OR r.store_code = sb.store_old_code
          )
    GROUP BY
        b.pos_store_id,
        sb.store_name,
        b.ds,
        r.dish_code
),

-- 当天沽清兜底,统计期当天发生过沽清的门店-日期-菜品，也认为是真实经营
current_day_sellout_fallback AS (
    SELECT DISTINCT
        pos_store_id,
        store_name,
        biz_date,
        dish_code,
        dish_name
    FROM sellout_window
    WHERE biz_date BETWEEN (SELECT start_date FROM date_scope)
                       AND (SELECT end_date FROM date_scope)
),

-- 生成最终分母集合,分母粒度为门店-日期-dish_code,口径：历史同星期销售白名单 OR 当天有销量 OR 当天有沽清
eligible_store_day_dish AS (
    SELECT DISTINCT
        w.pos_store_id,
        sb.store_name,
        w.stat_biz_date AS biz_date,
        w.dish_code,
        w.dish_name
    FROM dish_recent_sale_weekday_whitelist w
    JOIN store_base sb
      ON w.pos_store_id = sb.pos_store_id

    UNION

    SELECT DISTINCT
        pos_store_id,
        store_name,
        biz_date,
        dish_code,
        dish_name
    FROM current_day_sale_fallback

    UNION

    SELECT DISTINCT
        pos_store_id,
        store_name,
        biz_date,
        dish_code,
        dish_name
    FROM current_day_sellout_fallback
),

-- 分子
-- 真实经营白名单中的门店-日期-菜品，只要沽清窗口与 18:00-21:00 有交集，就计入一次,18:00-21:00 = [1080, 1260)
peak_sellout_store_day_dish AS (
    SELECT
        COUNT(DISTINCT CONCAT(w.pos_store_id, '_', w.biz_date, '_', w.dish_code)) AS peak_sellout_store_day_dish_cnt
    FROM eligible_store_day_dish w
    JOIN sellout_window s
      ON w.pos_store_id = s.pos_store_id
     AND w.biz_date = s.biz_date
     AND w.dish_code = s.dish_code
    WHERE s.sellout_start_min < 1260
      AND s.sellout_end_min >= 1080
),

-- 分母,真实经营白名单店菜日数
total_store_day_dish AS (
    SELECT
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS total_store_day_dish_cnt
    FROM eligible_store_day_dish
)

SELECT
    (SELECT start_date FROM date_scope) AS start_date,
    (SELECT end_date FROM date_scope) AS end_date,
    '18:00-21:00' AS peak_time_range,

    (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish) AS peak_sellout_store_day_dish_cnt,
    (SELECT total_store_day_dish_cnt FROM total_store_day_dish) AS total_store_day_dish_cnt,

    ROUND(
        CASE
            WHEN (SELECT total_store_day_dish_cnt FROM total_store_day_dish) = 0 THEN 0
            ELSE
                (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish)
                /
                (SELECT total_store_day_dish_cnt FROM total_store_day_dish)
                * 100
        END,
        2
    ) AS peak_real_operating_store_day_dish_sellout_rate
;




WITH price AS (
  SELECT
    material_code,
    city_name,
    ms,
    city_avg_price
  FROM uds.ads_fin_materials_average_price_mi
  WHERE ms = '202603'
    --ms = MAX_PT('uds.ads_fin_materials_average_price_mi')
    AND material_code = '1000538'
    AND city_name = '北京市'
),

daily_shop_consume AS (
  SELECT
    r.ds,
    SUBSTR(r.ds, 1, 6) AS ms,
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code,
    SUM(ABS(r.change_amount)) AS consume_qty
  FROM udi.src_chain_scm_material_change_record_hi r
  WHERE r.ds BETWEEN '20260424' AND '20260430'
    AND r.material_code = '1000538'
    AND r.change_type_name LIKE '%领用_员工餐%'
    AND r.shop_id IN (
	--   '49E73CB00FC64452000163E32A49200E',  -- 一百店
	--   '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
	--   'C133532EFC000000A60000000016E000',  -- 北京十一店
	--   '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
	--   'C133527B74000000A60000000016E000'   -- 二十二店
        '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        'C1335267BC000000A60000000016E000',  -- 北京二十六店
        '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        '4270A558C4C80CB1000163E06628F016',  -- 北京七十二店
        '4A0622D666C64452000163E32A492022'   -- 北京九十九店

	)
  GROUP BY
    r.ds,
    SUBSTR(r.ds, 1, 6),
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code
),

daily_shop_amount AS (
  SELECT
    c.ds,
    c.ms,
    c.shop_id,
    c.shop_code,
    c.shop_name,
    c.material_code,
    c.material_name,
    c.material_unit,
    c.material_unit_code,
    c.consume_qty,
    p.city_avg_price,
    c.consume_qty * p.city_avg_price AS consume_amount
  FROM daily_shop_consume c
  LEFT JOIN price p
    ON c.material_code = p.material_code
   AND p.ms = TO_CHAR(DATEADD(TO_DATE(CONCAT(c.ms, '01'), 'yyyymmdd'), -1, 'mm'),'yyyymm')
),

total_stat AS (
  SELECT
    material_code,
    material_name,
    material_unit,
    material_unit_code,
    SUM(consume_qty) AS total_consume_qty,
    SUM(consume_amount) AS total_consume_amount,
    COUNT(DISTINCT ds) AS consume_days,
    COUNT(DISTINCT shop_id) AS shop_cnt
  FROM daily_shop_amount
  GROUP BY
    material_code,
    material_name,
    material_unit,
    material_unit_code
)


-- SELECT
--   ds,
--   shop_id,
--   shop_code,
--   shop_name,
--   material_code,
--   material_name,
--   material_unit,
--   consume_qty,
--   city_avg_price,
--   consume_amount
-- FROM daily_shop_amount
-- ORDER BY ds, shop_code;

SELECT
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  total_consume_qty,
  total_consume_amount,
  consume_days,
  shop_cnt,
  CASE
    WHEN consume_days > 0 AND shop_cnt > 0
      THEN total_consume_amount / consume_days / shop_cnt
    ELSE 0
  END AS avg_consume_amount_per_shop_per_day
FROM total_stat
;




WITH dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND '20260430'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    where store_name = '北京二十二店'
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date,1,13),'-','') as busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0))  AS pay_quantity,
        SUM(NVL(pay_money, 0))     AS pay_money,
        SUM(NVL(sale_quantity, 0)) AS sale_quantity,
        SUM(NVL(sale_money, 0))    AS sale_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds ='20250530' 
    --and ds <= '20260505' 
    and REPLACE(SUBSTR(busi_date,1,13),'-','') BETWEEN '20250415' AND '20250530'
      --AND busi_date BETWEEN '20260506' AND '20260510'
      AND shop_id = 'C133527B74000000A60000000016E000'
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,
        s.sale_quantity,
        s.sale_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN 'standard'
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN 'dish_half'
            ELSE 'missing'
        END AS cost_match_type
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

daily_agg AS (
    SELECT
        busi_date,

        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(sale_quantity) AS sale_quantity,
        SUM(sale_money) AS sale_money,

        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        COUNT(DISTINCT dish_code) AS dish_cnt,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_money ELSE 0 END) AS missing_cost_pay_money,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_quantity ELSE 0 END) AS missing_cost_pay_quantity
    FROM sale_with_cost
    GROUP BY busi_date
)

SELECT
    busi_date,

    pay_quantity,
    pay_money,
    sale_quantity,
    sale_money,

    total_cost,
    gross_profit_money,
    gross_profit_rate,

    dish_cnt,
    missing_cost_pay_money,
    missing_cost_pay_quantity,

    CASE
        WHEN pay_money = 0 THEN NULL
        ELSE ROUND(missing_cost_pay_money / pay_money, 4)
    END AS missing_cost_pay_money_rate

FROM daily_agg
ORDER BY busi_date;


WITH date_scope AS (
    SELECT
        '20260506' AS start_date,
        '20260510' AS end_date,
        '20260510' AS yesterday,
        '20260506-20260510' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京二十二店' AS store_name
        -- UNION ALL SELECT '北京一百店'
        -- UNION ALL SELECT '北京新四十三店'
        -- SELECT '北京一百三十六店' AS store_name
        -- UNION ALL SELECT '北京二十六店'
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京七十二店'
        -- UNION ALL SELECT '北京九十九店'
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND (SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
      AND store_name IN (SELECT store_name FROM store_scope)
      AND dish_code IN (SELECT dish_code FROM dish_scope)
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_id IN (
         -- '49E73CB00FC64452000163E32A49200E',  -- 一百店
        --  '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
          'C133527B74000000A60000000016E000'   -- 二十二店
        --   '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        --   'C1335267BC000000A60000000016E000',  -- 北京二十六店
        --   '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        --   '4270A558C4C80CB1000163E06628F016',  -- 北京七十二店
        --   '4A0622D666C64452000163E32A492022'   -- 北京九十九店
      )
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
)
,

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 所有门店日均毛利额 = 总毛利额 / 日期天数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / COUNT(DISTINCT busi_date), 2)
        END AS avg_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_daily_gross_profit_money, -- 所有门店日均毛利额

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;

-- SELECT
--     shop_id,
--     shop_name,

--     SUM(pay_quantity) AS pay_quantity,
--     SUM(pay_money) AS pay_money,

--     SUM(total_cost) AS total_cost,
--     SUM(gross_profit_money) AS gross_profit_money,

--     CASE
--         WHEN SUM(pay_money) = 0 THEN NULL
--         ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
--     END AS gross_profit_rate,

--     COUNT(DISTINCT dish_code) AS dish_cnt,
--     COUNT(DISTINCT busi_date) AS day_cnt,

--     CASE
--         WHEN COUNT(DISTINCT busi_date) = 0 THEN NULL
--         ELSE ROUND(SUM(gross_profit_money) / COUNT(DISTINCT busi_date), 2)
--     END AS avg_daily_gross_profit_money

-- FROM sale_with_cost
-- GROUP BY
--     shop_id,
--     shop_name
-- ORDER BY
--     gross_profit_money DESC;



--周期
WITH dynamic_dish AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        dynamic_start_time,
        dynamic_end_time,
        SUM(CAST(NVL(sell_num, 0) AS DOUBLE)) AS sell_num,
        SUM(CAST(NVL(dish_num, 0) AS DOUBLE)) AS dish_num
    FROM udi.src_chain_scm_stock_task_dynamic_record_df
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('20250519', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND ds <= '20250519'
      AND REPLACE(SUBSTR(dynamic_start_time, 1, 10), '-', '') = ds
      AND shop_id IN (
		  '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
          'C1335267BC000000A60000000016E000',  -- 北京二十六店
          '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
          '4270A558C4C80CB1000163E06628F016',  -- 北京七十二店
          '4A0622D666C64452000163E32A492022'   -- 北京九十九店
      )
    GROUP BY
        ds,
        shop_id,
        dish_code,
        dynamic_start_time,
        dynamic_end_time
),

dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_unicode,
        dish_code,
        ds
    FROM cmdm.dim_itm_dish
	WHERE ds >= TO_CHAR(DATEADD(TO_DATE('20250519', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND ds <= '20250519'
      AND dish_unicode IS NOT NULL
),

dish_promotion AS (
    SELECT
        o.ds,
        o.pos_store_id AS shop_id,
        o.dish_code,
        d.dish_unicode,
        dd.dynamic_start_time,
        dd.dynamic_end_time,
        MAX(CAST(NVL(o.actual_price, 0) AS DOUBLE)) AS actual_price
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN dynamic_dish dd
      ON o.ds = dd.ds
     AND o.pos_store_id = dd.shop_id
     AND o.dish_code = dd.dish_code
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) >= dd.dynamic_start_time
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) < dd.dynamic_end_time
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('20250519', 'yyyyMMdd'), -6, 'dd'), 'yyyyMMdd')
	  AND o.ds <= '20250519'
      AND NVL(o.dish_abnormal_status, '') NOT IN ('retreat', 'freeCharge', 'gift')
      AND o.dish_code IN ('90001866','90001871','90001872','90004293','90004294','90004875',
        '90004338','90005387','90001875','90007851','90007856','90008060','90004292',
        '90008018','90007409','90007424','90004669','90002013','90002014','90009342',
        '90009343','90007904','90007905','90008392','90001868','90001870','90001874',
        '90001873','90004495','90004499','90004500','90004496','90004497','70001216')
    GROUP BY
        o.ds,
        o.pos_store_id,
        o.dish_code,
        d.dish_unicode,
        dd.dynamic_start_time,
        dd.dynamic_end_time
),

dish_result AS (
    SELECT
        dd.ds,
        dd.shop_id,
        dd.shop_name,
        dd.shop_code,
        dd.dish_code,
        dd.dish_name,
        dd.dynamic_start_time,
        dd.dynamic_end_time,
        dd.dish_num,
        dd.sell_num,
        p.dish_unicode,
        COALESCE(p.actual_price, 0) AS actual_price,
        COALESCE(p.actual_price, 0) * 0.69 AS promotion_price,
        COALESCE(dd.sell_num, 0) * COALESCE(p.actual_price, 0) * 0.69 AS dynamic_promotion_price_money
    FROM dynamic_dish dd
    LEFT JOIN dish_promotion p
      ON dd.ds = p.ds
     AND dd.shop_id = p.shop_id
     AND dd.dish_code = p.dish_code
     AND dd.dynamic_start_time = p.dynamic_start_time
     AND dd.dynamic_end_time = p.dynamic_end_time
),

store_result AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        COUNT(DISTINCT dish_code) AS promotion_dish_cnt,
        SUM(dish_num) AS total_dish_num,
        SUM(sell_num) AS total_sell_num,
        SUM(dynamic_promotion_price_money) AS store_promotion_price_money
    FROM dish_result
    GROUP BY
        ds,
        shop_id
)

SELECT
    ds,
    COUNT(DISTINCT shop_id) AS promotion_shop_cnt,
    SUM(promotion_dish_cnt) AS promotion_dish_cnt_sum,
    SUM(total_dish_num) AS total_dish_num,
    SUM(total_sell_num) AS total_sell_num,
    ROUND(SUM(store_promotion_price_money), 2) AS total_promotion_price_money
FROM store_result
GROUP BY
    ds
ORDER BY
    ds;




WITH org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216', '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

base_event AS (
    SELECT
        s.store_code,
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20260518' AND '20260524'
      AND s.create_time IS NOT NULL
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) IN (
    '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
    'E66F7658D00000008A0000000014B00C',  -- 北京二十六店
    '45E66B47D4F7EC3C000163E06011D03D'  -- 北京八十二店
        --   '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        --   'C1335267BC000000A60000000016E000',  -- 北京二十六店
        --   '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        --   '4270A558C4C80CB1000163E06628F016',  -- 北京七十二店
        --   '4A0622D666C64452000163E32A492022'   -- 北京九十九店
      )
),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        TO_CHAR(local_create_time, 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,
        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
    WHERE TO_CHAR(local_create_time, 'yyyymmdd') BETWEEN '20260518' AND '20260524'
),

sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY pos_store_id, dish_code, biz_date, grp_id
),

sellout_hour_detail AS (
    SELECT pos_store_id, store_name, biz_date, 0 AS hour_of_day, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 59   AND sellout_end_min >= 0
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 119  AND sellout_end_min >= 60
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 179  AND sellout_end_min >= 120
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 239  AND sellout_end_min >= 180
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 299  AND sellout_end_min >= 240
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 359  AND sellout_end_min >= 300
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 419  AND sellout_end_min >= 360
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 479  AND sellout_end_min >= 420
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 539  AND sellout_end_min >= 480
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 599  AND sellout_end_min >= 540
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 659 AND sellout_end_min >= 600
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 719 AND sellout_end_min >= 660
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 779 AND sellout_end_min >= 720
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 839 AND sellout_end_min >= 780
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 899 AND sellout_end_min >= 840
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 959 AND sellout_end_min >= 900
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1019 AND sellout_end_min >= 960
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1079 AND sellout_end_min >= 1020
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1139 AND sellout_end_min >= 1080
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1199 AND sellout_end_min >= 1140
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1259 AND sellout_end_min >= 1200
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1319 AND sellout_end_min >= 1260
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1379 AND sellout_end_min >= 1320
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1439 AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS sellout_cnt
    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        COALESCE(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
),

peak_ratio_result AS (
    SELECT
        SUM(CASE WHEN hour_of_day IN (18, 19, 20) THEN sellout_cnt ELSE 0 END) AS peak_sellout_cnt,
        SUM(sellout_cnt) AS total_sellout_cnt
    FROM ratio_result
)

SELECT
    '18:00-21:00' AS `高峰时间段`,
    peak_sellout_cnt AS `高峰沽清数量`,
    total_sellout_cnt AS `总沽清数量`,
    ROUND(
        CASE
            WHEN total_sellout_cnt = 0 THEN 0
            ELSE peak_sellout_cnt / total_sellout_cnt * 100
        END,
        2
    ) AS `高峰沽清占比`
FROM peak_ratio_result;



WITH date_scope AS (
    SELECT
        '20260424' AS start_date,
        '20260430' AS end_date
),

org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS ( 
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216', '鲜切胸口朥'
),

store_scope AS (
    SELECT '北京二十二店' AS store_name 
    -- UNION ALL
    -- SELECT '北京一百店' 
    -- UNION ALL
    -- SELECT '北京新四十三店'
),

-- 目标门店
-- 用组织映射表确认目标门店对应的 pos_store_id
store_base AS (
    SELECT DISTINCT
        pos_store_id,
        store_name
    FROM org_mapping_dedup
    WHERE store_name IN (SELECT store_name FROM store_scope)
      AND pos_store_id IS NOT NULL
),

-- 原始沽清事件
-- 用 ds BETWEEN start_date AND end_date 控制统计窗口
base_event AS (
    SELECT
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,
        TO_CHAR(s.create_time, 'yyyymmdd') AS biz_date,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
        ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
        ON s.store_code = m2.store_old_code
    JOIN target_dish t
        ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN (SELECT start_date FROM date_scope)
                   AND (SELECT end_date FROM date_scope)
      AND s.create_time IS NOT NULL
      AND TO_CHAR(s.create_time, 'yyyymmdd')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND COALESCE(m1.store_name, m2.store_name) IN (SELECT store_name FROM store_scope)
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) IS NOT NULL
),

-- 沽清事件转分钟区间
sellout_event_valid AS (
    SELECT
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,

        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,

        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
),

-- 清洗异常时间
sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

-- 标记同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

-- 生成沽清区间分组
sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

-- 合并同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_window AS (
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_code,
        biz_date,
        grp_id
),

-- 分子：统计期内 18:00-21:00 发生过沽清的门店-日期-菜品数
-- 18:00-21:00 对应分钟区间 [1080, 1260)
-- 只要沽清窗口与晚高峰有交集，就计入一次
peak_sellout_store_day_dish AS (
    SELECT
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS peak_sellout_store_day_dish_cnt
    FROM sellout_window
    WHERE sellout_start_min < 1260
      AND sellout_end_min >= 1080
),

-- 分母：目标门店数 × 日期天数 × 目标菜品数
-- 不展开 date_dim，直接用 start_date / end_date 计算天数
total_store_day_dish AS (
    SELECT
        (SELECT COUNT(DISTINCT pos_store_id) FROM store_base)
        *
        (
            DATEDIFF(
                TO_DATE((SELECT end_date FROM date_scope), 'yyyymmdd'),
                TO_DATE((SELECT start_date FROM date_scope), 'yyyymmdd'),
                'dd'
            ) + 1
        )
        *
        (SELECT COUNT(DISTINCT dish_code) FROM target_dish)
        AS total_store_day_dish_cnt
)

-- 输出晚高峰店菜日沽清率
SELECT
    (SELECT start_date FROM date_scope) AS start_date,
    (SELECT end_date FROM date_scope) AS end_date,
    '18:00-21:00' AS peak_time_range,

    (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish) AS peak_sellout_store_day_dish_cnt,
    (SELECT total_store_day_dish_cnt FROM total_store_day_dish) AS total_store_day_dish_cnt,

    ROUND(
        CASE
            WHEN (SELECT total_store_day_dish_cnt FROM total_store_day_dish) = 0 THEN 0
            ELSE
                (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish)
                /
                (SELECT total_store_day_dish_cnt FROM total_store_day_dish)
                * 100
        END,
        2
    ) AS peak_store_day_dish_sellout_rate
    ;


WITH date_scope AS (
    SELECT
        '20250513' AS start_date,
        '20250519' AS end_date
),

org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

store_scope AS (
    SELECT '北京二十二店' AS store_name
    -- UNION ALL
    -- SELECT '北京一百店'
    -- UNION ALL
    -- SELECT '北京新四十三店'
),

-- 目标门店
store_base AS (
    SELECT DISTINCT
        pos_store_id,
        store_code,
        store_old_code,
        store_name
    FROM org_mapping_dedup
    WHERE store_name IN (SELECT store_name FROM store_scope)
      AND pos_store_id IS NOT NULL
),

-- 日历星期表
-- 覆盖统计期，以及统计期首日往前 28 天的历史窗口
calendar_weekday_hist AS (
    SELECT
        biz_date,
        week_day
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(
                DATEADD(
                    TO_DATE((SELECT start_date FROM date_scope), 'yyyymmdd'),
                    -28,
                    'dd'
                ),
                'yyyymmdd'
              )
          AND TO_CHAR(use_date, 'yyyymmdd') <= (SELECT end_date FROM date_scope)
    ) t
    WHERE rn = 1
),

-- 菜品部位映射规则
beef_dish_part_map_rule AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        CAST(is_active AS BIGINT) AS is_active,
        rule_version
    FROM (
        -- explicit：明确部位（含三拼）
        SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004293','1009060','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004294','1009059','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004875','1010714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004338','1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- substitute：可替代主部位
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1009061','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004292','1020016','优选鲜切嫩牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014370','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004669','1010274','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002013','1014220','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009342','1019688','现煎鲜牛肉饼汉堡','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90009343','1019710','现煎鲜牛肉饼汉堡儿童餐','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016901','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007904','1016900','现炖牛肉鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016903','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90007905','1016902','珍味心肝鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017859','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90008392','1017858','牛肉燕麦鲜蔬料理','substitute','可替代主部位','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- other：其他部位
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'
        UNION ALL SELECT '*','70001216','78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v6_bom_weight_kg_to_gram'

        -- 十一店特例：孜然鲜切牛肉、沙姜鲜切牛肉使用匙柄部位
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v7_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),

-- 黄卡有的走黄卡逻辑
beef_fixed_weight_rule AS (
    SELECT
        dish_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90001866',100
        UNION ALL SELECT '90001871',100
        UNION ALL SELECT '90001872',100
        UNION ALL SELECT '90004293',100
        UNION ALL SELECT '90004294',100
        UNION ALL SELECT '90007851',100
        UNION ALL SELECT '90007856',100
        UNION ALL SELECT '90008060',100
        UNION ALL SELECT '90004292',100
        UNION ALL SELECT '90008018',100
        UNION ALL SELECT '90007409',100
        UNION ALL SELECT '90007424',100
        UNION ALL SELECT '90004669',80
        UNION ALL SELECT '90001868',100
        UNION ALL SELECT '90001870',100
        UNION ALL SELECT '90001874',80
        UNION ALL SELECT '90001873',80
        UNION ALL SELECT '90004495',80
        UNION ALL SELECT '90004499',100
        UNION ALL SELECT '90004500',100
        UNION ALL SELECT '90004496',80
        UNION ALL SELECT '90004497',80
        UNION ALL SELECT '70001216',80
    ) t(dish_code, beef_gram_per_serving)
),

-- 三拼四拼走黄卡逻辑
beef_part_weight_override_rule AS (
    SELECT
        dish_code,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving
    FROM (
        SELECT '90004875','吊龙',50
        UNION ALL SELECT '90004875','肥胼',50
        UNION ALL SELECT '90004875','嫩肉',50
        UNION ALL SELECT '90004338','吊龙',70
        UNION ALL SELECT '90004338','肥胼',70
        UNION ALL SELECT '90004338','嫩肉',70
        UNION ALL SELECT '90005387','吊龙',55
        UNION ALL SELECT '90005387','肥胼',55
        UNION ALL SELECT '90005387','嫩肉',100
        UNION ALL SELECT '90001875','吊龙',50
        UNION ALL SELECT '90001875','肥胼',50
        UNION ALL SELECT '90001875','嫩肉',50
        UNION ALL SELECT '90001875','匙肉',50
    ) t(dish_code, part_code, beef_gram_per_serving)
),

-- 黄卡没有的走 BOM 逻辑
beef_bom_weight_rule_raw AS (
    SELECT
        CAST(dish_unicode AS STRING) AS dish_unicode,
        CAST(stock_usage AS DOUBLE) * 1000 AS beef_gram_per_serving,
        priority,
        ds,
        ROW_NUMBER() OVER (
            PARTITION BY CAST(dish_unicode AS STRING)
            ORDER BY CAST(priority AS BIGINT) ASC, ds DESC
        ) AS rn
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND material_code = '1000538'
      AND CAST(dish_unicode AS STRING) IN (
          '1014221','1014220',
          '1004215',
          '1019688',
          '1019710',
          '1016901','1016900',
          '1016903','1016902',
          '1017859','1017858'
      )
      AND stock_usage IS NOT NULL
),

beef_bom_weight_rule AS (
    SELECT
        dish_unicode,
        beef_gram_per_serving
    FROM beef_bom_weight_rule_raw
    WHERE rn = 1
),

beef_dish_part_rule AS (
    SELECT
        u.store_code,
        u.dish_code,
        u.dish_unicode,
        u.dish_name,
        u.part_class,
        u.part_code,
        CAST(
            COALESCE(
                o.beef_gram_per_serving,
                f.beef_gram_per_serving,
                b.beef_gram_per_serving
            ) AS DOUBLE
        ) AS beef_gram_per_serving,
        u.effective_start_date,
        u.effective_end_date,
        u.is_active,
        u.rule_version,
        GETDATE() AS etl_time
    FROM beef_dish_part_map_rule u
    LEFT JOIN beef_part_weight_override_rule o
      ON u.dish_code = o.dish_code
     AND u.part_code = o.part_code
    LEFT JOIN beef_fixed_weight_rule f
      ON u.dish_code = f.dish_code
    LEFT JOIN beef_bom_weight_rule b
      ON u.dish_unicode = b.dish_unicode
),

-- 其次，把 bizdate 调整为统计区间口径
-- 原逻辑是 '${bizdate}' BETWEEN effective_start_date AND effective_end_date
-- 这里先保留与统计区间有交集的规则，后续在白名单中再按 d.biz_date 判断当天规则是否有效
rule_active_for_stat AS (
    SELECT
        r.store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        CAST(r.beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        r.effective_start_date,
        r.effective_end_date,
        r.rule_version
    FROM beef_dish_part_rule r
    WHERE r.is_active = 1
      AND r.effective_start_date <= (SELECT end_date FROM date_scope)
      AND r.effective_end_date >= (SELECT start_date FROM date_scope)
),

-- 其次，规则去重映射
-- 历史销量表通过 dish_unicode 关联，但最终统计口径是 dish_code
-- 这里按 store_code + dish_code + dish_unicode + 规则有效期 去重，避免三拼/多部位规则导致销量重复累加
rule_dish_code_map_for_stat AS (
    SELECT
        store_code,
        dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,

        -- 同一个 dish_code + dish_unicode 如果既有 explicit/substitute 又有 other，
        -- 白名单阈值优先按 explicit/substitute 处理，避免 MAX(part_class) 的字典序不稳定
        CASE
            WHEN MAX(CASE WHEN part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                THEN 'explicit'
            ELSE 'other'
        END AS part_class,

        effective_start_date,
        effective_end_date
    FROM rule_active_for_stat
    GROUP BY
        store_code,
        dish_code,
        dish_unicode,
        effective_start_date,
        effective_end_date
),

-- 目标菜品池
-- 用 dish_code 作为最终统计口径，但保留 dish_unicode 用于关联历史销量表
target_dish_rule AS (
    SELECT
        dish_code,
        MAX(dish_name) AS dish_name
    FROM rule_dish_code_map_for_stat
    GROUP BY
        dish_code
),

-- 统计期日期及星期几
-- 依赖已有 calendar_weekday_hist，字段为 biz_date, week_day
stat_calendar AS (
    SELECT
        biz_date,
        week_day
    FROM calendar_weekday_hist
    WHERE biz_date BETWEEN (SELECT start_date FROM date_scope)
                       AND (SELECT end_date FROM date_scope)
),

-- 其次，生成门店-菜品-统计日真实经营白名单
-- 历史销量表没有 dish_code，必须通过 dish_unicode 关联规则表
-- 但这里先用去重后的 rule_dish_code_map_for_stat，避免同一销量行被多部位规则重复累加
-- 同时按 d.biz_date 判断规则当天是否有效，避免区间规则交集带来的跨日规则污染
dish_recent_sale_weekday_whitelist AS (
    SELECT
        d.biz_date AS stat_biz_date,
        b.pos_store_id,
        r.dish_code,
        MAX(r.dish_name) AS dish_name,
        d.week_day,

        CASE
            WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                THEN 'explicit'
            ELSE 'other'
        END AS part_class,

        COUNT(DISTINCT CASE
            WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
            THEN b.ds
            ELSE NULL
        END) AS sale_days,

        SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM stat_calendar d
    JOIN calendar_weekday_hist c
      ON c.week_day = d.week_day
     AND c.biz_date < d.biz_date
     AND c.biz_date >= TO_CHAR(
            DATEADD(TO_DATE(d.biz_date, 'yyyymmdd'), -28, 'dd'),
            'yyyymmdd'
         )
    JOIN argo_2.dwd_forecast_dish_basedata_df b
      ON b.ds = c.biz_date
    JOIN rule_dish_code_map_for_stat r
      ON b.dish_unicode = r.dish_unicode
     AND r.effective_start_date <= d.biz_date
     AND r.effective_end_date >= d.biz_date
    JOIN store_base sb
      ON b.pos_store_id = sb.pos_store_id
    WHERE b.dish_unicode IS NOT NULL
      AND (
            r.store_code = '*'
            OR r.store_code = sb.store_code
            OR r.store_code = sb.store_old_code
          )
    GROUP BY
        d.biz_date,
        b.pos_store_id,
        r.dish_code,
        d.week_day
    HAVING
        (
            CASE
                WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                    THEN 'explicit'
                ELSE 'other'
            END IN ('explicit', 'substitute')
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 2
        )
        OR
        (
            CASE
                WHEN MAX(CASE WHEN r.part_class IN ('explicit', 'substitute') THEN 1 ELSE 0 END) = 1
                    THEN 'explicit'
                ELSE 'other'
            END = 'other'
            AND COUNT(DISTINCT CASE
                WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0
                THEN b.ds
                ELSE NULL
            END) >= 2
            AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 3
        )
),

-- 其次，生成最终分母集合
-- 分母粒度为门店-日期-dish_code
eligible_store_day_dish AS (
    SELECT DISTINCT
        w.pos_store_id,
        sb.store_name,
        w.stat_biz_date AS biz_date,
        w.dish_code,
        w.dish_name
    FROM dish_recent_sale_weekday_whitelist w
    JOIN store_base sb
      ON w.pos_store_id = sb.pos_store_id
),

-- 原始沽清事件
base_event AS (
    SELECT
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        MAX(t.dish_name) AS dish_name,
        TO_CHAR(s.create_time, 'yyyymmdd') AS biz_date,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
        ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
        ON s.store_code = m2.store_old_code
    JOIN target_dish_rule t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN (SELECT start_date FROM date_scope)
                   AND (SELECT end_date FROM date_scope)
      AND s.create_time IS NOT NULL
      AND TO_CHAR(s.create_time, 'yyyymmdd')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND COALESCE(m1.store_name, m2.store_name) IN (SELECT store_name FROM store_scope)
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) IS NOT NULL
    GROUP BY
        COALESCE(m1.pos_store_id, m2.pos_store_id),
        COALESCE(m1.store_name, m2.store_name),
        s.dish_code,
        TO_CHAR(s.create_time, 'yyyymmdd'),
        s.create_time,
        s.cancle_time
),

-- 沽清事件转分钟区间
sellout_event_valid AS (
    SELECT
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,

        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,

        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
),

-- 清洗异常时间
sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

-- 标记同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

-- 生成沽清区间分组
sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

-- 合并同一门店、同一天、同一菜品的连续或重叠沽清区间
sellout_window AS (
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_code,
        biz_date,
        grp_id
),

-- 分子
-- 真实经营白名单中的门店-日期-菜品，只要沽清窗口与 18:00-21:00 有交集，就计入一次
-- 18:00-21:00 = [1080, 1260)
peak_sellout_store_day_dish AS (
    SELECT
        COUNT(DISTINCT CONCAT(w.pos_store_id, '_', w.biz_date, '_', w.dish_code)) AS peak_sellout_store_day_dish_cnt
    FROM eligible_store_day_dish w
    JOIN sellout_window s
      ON w.pos_store_id = s.pos_store_id
     AND w.biz_date = s.biz_date
     AND w.dish_code = s.dish_code
    WHERE s.sellout_start_min < 1260
      AND s.sellout_end_min >= 1080
),

-- 分母
-- 真实经营白名单店菜日数
total_store_day_dish AS (
    SELECT
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS total_store_day_dish_cnt
    FROM eligible_store_day_dish
)

SELECT
    (SELECT start_date FROM date_scope) AS start_date,
    (SELECT end_date FROM date_scope) AS end_date,
    '18:00-21:00' AS peak_time_range,

    (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish) AS peak_sellout_store_day_dish_cnt,
    (SELECT total_store_day_dish_cnt FROM total_store_day_dish) AS total_store_day_dish_cnt,

    ROUND(
        CASE
            WHEN (SELECT total_store_day_dish_cnt FROM total_store_day_dish) = 0 THEN 0
            ELSE
                (SELECT peak_sellout_store_day_dish_cnt FROM peak_sellout_store_day_dish)
                /
                (SELECT total_store_day_dish_cnt FROM total_store_day_dish)
                * 100
        END,
        2
    ) AS peak_real_operating_store_day_dish_sellout_rate
;










    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    AND store_name LIKE "%北京四十五店%"

    ;




WITH dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND '20260517'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    where 
    --store_name = '北京二十二店'
    store_name = '北京九十九店'
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date,1,13),'-','') as busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0))  AS pay_quantity,
        SUM(NVL(pay_money, 0))     AS pay_money,
        SUM(NVL(sale_quantity, 0)) AS sale_quantity,
        SUM(NVL(sale_money, 0))    AS sale_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds ='20250430' 
    --and ds <= '20260505' 
    and REPLACE(SUBSTR(busi_date,1,13),'-','') BETWEEN '20250424' AND '20250430'
      --AND busi_date BETWEEN '20260501' AND '20260505'
      --AND shop_id = 'C133527B74000000A60000000016E000'
      AND shop_id = '4A0622D666C64452000163E32A492022'
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,
        s.sale_quantity,
        s.sale_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN 'standard'
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN 'dish_half'
            ELSE 'missing'
        END AS cost_match_type
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

daily_agg AS (
    SELECT
        busi_date,

        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(sale_quantity) AS sale_quantity,
        SUM(sale_money) AS sale_money,

        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        COUNT(DISTINCT dish_code) AS dish_cnt,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_money ELSE 0 END) AS missing_cost_pay_money,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_quantity ELSE 0 END) AS missing_cost_pay_quantity
    FROM sale_with_cost
    GROUP BY busi_date
)

SELECT
    busi_date,

    pay_quantity,
    pay_money,
    sale_quantity,
    sale_money,

    total_cost,
    gross_profit_money,
    gross_profit_rate,

    dish_cnt,
    missing_cost_pay_money,
    missing_cost_pay_quantity,

    CASE
        WHEN pay_money = 0 THEN NULL
        ELSE ROUND(missing_cost_pay_money / pay_money, 4)
    END AS missing_cost_pay_money_rate

FROM daily_agg
ORDER BY busi_date;


WITH dynamic_dish AS (
    SELECT
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        MAX(dish_standard_code) AS dish_standard_code,
        MAX(dish_standard_name) AS dish_standard_name,
        dynamic_start_time,
        dynamic_end_time,
        SUM(CAST(NVL(sell_num, 0) AS DOUBLE)) AS sell_num,
        SUM(CAST(NVL(dish_num, 0) AS DOUBLE)) AS dish_num
    FROM udi.src_chain_scm_stock_task_dynamic_record_df
    WHERE ds = '20260518'
      AND REPLACE(SUBSTR(dynamic_start_time, 1, 10), '-', '') = '20260518'
    GROUP BY
        shop_id,
        dish_code,
        dynamic_start_time,
        dynamic_end_time
),

dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds = '20260518'
      AND dish_unicode IS NOT NULL
),

promo_order_dish AS (
    SELECT
        o.ds,
        o.pos_store_id AS shop_id,
        o.store_code,
        o.store_name,
        o.pos_id,
        o.bill_no,
        o.dish_code,
        MAX(o.dish_name) AS order_dish_name,
        d.dish_unicode,

        dd.dynamic_start_time,
        dd.dynamic_end_time,

        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS promo_dish_qty,

        MAX(CAST(NVL(o.actual_price, 0) AS DOUBLE)) AS actual_price,
        COUNT(DISTINCT CAST(NVL(o.actual_price, 0) AS DOUBLE)) AS actual_price_cnt,

        SUM(
            CAST(NVL(o.quantity, 0) AS DOUBLE)
            * CAST(NVL(o.dish_price, 0) AS DOUBLE)
        ) AS promo_origin_money,

        SUM(CAST(NVL(o.dish_discount_money, 0) AS DOUBLE)) AS dish_discount_money,
        SUM(CAST(NVL(o.avg_bill_discount_money, 0) AS DOUBLE)) AS avg_bill_discount_money,
        SUM(CAST(NVL(o.ignore_money, 0) AS DOUBLE)) AS ignore_money

    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN dynamic_dish dd
      ON o.pos_store_id = dd.shop_id
     AND o.dish_code = dd.dish_code
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) >= dd.dynamic_start_time
     AND FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)) <= dd.dynamic_end_time
    WHERE o.ds = '20260518'
      AND o.dish_type = '1'
      AND o.parent_id IS NULL
      AND NVL(o.dish_abnormal_status, '') NOT IN ('retreat', 'freeCharge', 'gift')
      AND d.dish_unicode IN (
          '1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472','1003931','1016682',
          '1016692','1017220','1009061','1020016','1017172','1015753','1015761','1014370','1014613','1010274',
          '1014221','1014220','1004215','1019688','1019710','1016901','1016900','1016903','1016902','1017859',
          '1017858','1003923','1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
          '78526'
      )
    GROUP BY
        o.ds,
        o.pos_store_id,
        o.store_code,
        o.store_name,
        o.pos_id,
        o.bill_no,
        o.dish_code,
        d.dish_unicode,
        dd.dynamic_start_time,
        dd.dynamic_end_time
),

bill AS (
    SELECT
        ds,
        store_code,
        pos_id,
        bill_no,
        SUM(
            CASE
                WHEN promotion_money IS NULL
                  OR promotion_money = ''
                  OR promotion_money = '\\N'
                THEN 0
                ELSE CAST(promotion_money AS DOUBLE)
            END
        ) AS bill_promotion_money
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE ds = '20260518'
      AND pay_status = '2'
    GROUP BY
        ds,
        store_code,
        pos_id,
        bill_no
),

bill_promo_base AS (
    SELECT
        pod.*,
        COALESCE(b.bill_promotion_money, 0) AS bill_promotion_money,

        SUM(pod.promo_dish_qty) OVER (
            PARTITION BY pod.ds, pod.store_code, pod.pos_id, pod.bill_no
        ) AS bill_promo_dish_total_qty

    FROM promo_order_dish pod
    LEFT JOIN bill b
      ON pod.ds = b.ds
     AND pod.store_code = b.store_code
     AND pod.pos_id = b.pos_id
     AND pod.bill_no = b.bill_no
),

dish_promotion AS (
    SELECT
        shop_id,
        store_code,
        dish_code,
        dish_unicode,
        dynamic_start_time,
        dynamic_end_time,

        SUM(promo_dish_qty) AS order_promo_dish_qty,

        MAX(actual_price) AS actual_price,
        MAX(actual_price_cnt) AS actual_price_cnt,

        SUM(promo_origin_money) AS promo_origin_money,
        SUM(dish_discount_money) AS dish_discount_money,
        SUM(avg_bill_discount_money) AS avg_bill_discount_money,
        SUM(ignore_money) AS ignore_money,

        SUM(
            CASE
                WHEN COALESCE(bill_promo_dish_total_qty, 0) = 0 THEN 0
                ELSE bill_promotion_money * promo_dish_qty / bill_promo_dish_total_qty
            END
        ) AS allocated_promotion_money,

        COUNT(DISTINCT CONCAT(pos_id, '_', bill_no)) AS bill_cnt

    FROM bill_promo_base
    GROUP BY
        shop_id,
        store_code,
        dish_code,
        dish_unicode,
        dynamic_start_time,
        dynamic_end_time
)

SELECT
    dd.shop_id,
    dd.shop_name,
    dd.shop_code,
    dd.dish_code,
    dd.dish_name,
    dd.dynamic_start_time,
    dd.dynamic_end_time,
    dd.dish_num,
    dd.sell_num,

    p.dish_unicode,

    COALESCE(p.actual_price, 0) AS actual_price,
    COALESCE(p.actual_price_cnt, 0) AS actual_price_cnt,

    COALESCE(dd.sell_num, 0)
      * COALESCE(p.actual_price, 0) AS dynamic_actual_price_money,

    COALESCE(p.order_promo_dish_qty, 0) AS order_promo_dish_qty,
    COALESCE(p.promo_origin_money, 0) AS promo_origin_money,

    COALESCE(p.dish_discount_money, 0) AS dish_discount_money,
    COALESCE(p.avg_bill_discount_money, 0) AS avg_bill_discount_money,
    COALESCE(p.ignore_money, 0) AS ignore_money,

    COALESCE(p.allocated_promotion_money, 0) AS allocated_promotion_money,

    CASE
        WHEN COALESCE(p.order_promo_dish_qty, 0) = 0 THEN 0
        ELSE p.allocated_promotion_money / p.order_promo_dish_qty
    END AS unit_promotion_money,

    COALESCE(dd.sell_num, 0)
    *
    CASE
        WHEN COALESCE(p.order_promo_dish_qty, 0) = 0 THEN 0
        ELSE p.allocated_promotion_money / p.order_promo_dish_qty
    END AS dynamic_total_promotion_money,

    p.bill_cnt

FROM dynamic_dish dd
LEFT JOIN dish_promotion p
  ON dd.shop_id = p.shop_id
 AND dd.dish_code = p.dish_code
 AND dd.dynamic_start_time = p.dynamic_start_time
 AND dd.dynamic_end_time = p.dynamic_end_time
WHERE dd.shop_id = 'C133527B74000000A60000000016E000'
ORDER BY
    dd.shop_id,
    dd.dish_code,
    dd.dynamic_start_time;





WITH dynamic_dish AS (
    SELECT
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        MAX(dish_standard_code) AS dish_standard_code,
        MAX(dish_standard_name) AS dish_standard_name,
        MIN(dynamic_start_time) AS dynamic_start_time,
        MAX(dynamic_end_time) AS dynamic_end_time,
        SUM(CAST(NVL(sell_num, 0) AS DOUBLE)) AS sell_num,
        SUM(CAST(NVL(dish_num, 0) AS DOUBLE)) AS dish_num
    FROM udi.src_chain_scm_stock_task_dynamic_record_df
    WHERE ds = '20260518'
      AND REPLACE(SUBSTR(dynamic_start_time, 1, 10), '-', '') = '20260518'
    GROUP BY
        shop_id,
        dish_code
),

dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('20260518', 'yyyymmdd'), -60 - 1, 'dd'), 'yyyymmdd')
      AND ds <= '20260518'
      AND dish_unicode IS NOT NULL
),


order_dish AS (
    SELECT
        o.ds,
        o.pos_store_id AS shop_id,
        o.store_code,
        o.pos_id,
        o.bill_no,
        o.dish_code,
        MAX(o.dish_name) AS order_dish_name,
        d.dish_unicode,

        SUM(
            CAST(NVL(o.quantity, 0) AS DOUBLE) * CAST(NVL(o.dish_price, 0) AS DOUBLE)
        ) AS dynamic_origin_money
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN dynamic_dish td
      ON o.pos_store_id = td.shop_id
     AND o.dish_code = td.dish_code
    WHERE o.ds = '20260518'
      AND d.dish_unicode IN (
          '1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472','1003931','1016682',
          '1016692','1017220','1009061','1020016','1017172','1015753','1015761','1014370','1014613','1010274',
          '1014221','1014220','1004215','1019688','1019710','1016901','1016900','1016903','1016902','1017859',
          '1017858','1003923','1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
          '78526'
      )
    GROUP BY
        o.ds,
        o.pos_store_id,
        o.store_code,
        o.pos_id,
        o.bill_no,
        o.dish_code,
        d.dish_unicode
),

bill AS (
    SELECT
        ds,
        store_code,
        pos_id,
        bill_no,
        SUM(CAST(NVL(promotion_money, 0) AS DOUBLE)) AS bill_promotion_money
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE ds = '20260518'
      AND pay_status = '2'
    GROUP BY
        ds,
        store_code,
        pos_id,
        bill_no
),


dish_promotion_price AS (
    SELECT
        o.shop_id,
        o.store_code,
        o.dish_code,
        o.dish_unicode,

        SUM(o.dynamic_origin_money) AS dynamic_origin_money,

        AVG(COALESCE(b.bill_promotion_money, 0)) AS unit_promotion_money,
        MIN(b.bill_promotion_money) AS min_unit_promotion_money,
        MAX(b.bill_promotion_money) AS max_unit_promotion_money,

        COUNT(DISTINCT CONCAT(o.pos_id, '_', o.bill_no)) AS bill_cnt

    FROM order_dish o
    INNER JOIN bill b
      ON o.ds = b.ds
     AND o.store_code = b.store_code
     AND o.pos_id = b.pos_id
     AND o.bill_no = b.bill_no
    GROUP BY
        o.shop_id,
        o.store_code,
        o.dish_code,
        o.dish_unicode
)

SELECT
    dd.shop_id,
    dd.shop_name,
    dd.shop_code,
    dd.dish_code,
    dd.dish_name,
    dd.dynamic_start_time,
    dd.dynamic_end_time,
    dd.sell_num,
    dd.dish_num,
    p.dish_unicode,

    CASE
        WHEN COALESCE(dd.sell_num, 0) = 0 THEN 0
        ELSE COALESCE(p.dynamic_origin_money, 0) / dd.sell_num
    END AS unit_origin_money,

    COALESCE(p.dynamic_origin_money, 0) AS dynamic_origin_money,


    COALESCE(p.unit_promotion_money, 0) AS unit_promotion_money,


    COALESCE(dd.sell_num, 0) * COALESCE(p.unit_promotion_money, 0) AS dynamic_promotion_money,

    SUM(
        COALESCE(dd.sell_num, 0) * COALESCE(p.unit_promotion_money, 0)
    ) OVER(PARTITION BY dd.shop_id) AS shop_dynamic_total_promotion_money,

    p.bill_cnt

FROM dynamic_dish dd
LEFT JOIN dish_promotion_price p
  ON dd.shop_id = p.shop_id
 AND dd.dish_code = p.dish_code
WHERE dd.shop_id = 'C133527B74000000A60000000016E000'
ORDER BY
    dd.shop_id,
    dd.dish_code;






WITH dynamic_dish AS (
    SELECT
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        MAX(dish_standard_code) AS dish_standard_code,
        MAX(dish_standard_name) AS dish_standard_name,
        MIN(dynamic_start_time) AS dynamic_start_time,
        SUM(CAST(NVL(sell_num, 0) AS DOUBLE)) AS sell_num,
        SUM(CAST(NVL(dish_num, 0) AS DOUBLE)) AS dish_num
    FROM udi.src_chain_scm_stock_task_dynamic_record_df
    WHERE ds = '20260518'
      AND REPLACE(SUBSTR(dynamic_start_time, 1, 10), '-', '') = '20260518'
    GROUP BY
        shop_id,
        dish_code
),

dish_dim_history AS (
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('20260518', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND ds <= '20260518'
      AND dish_unicode IS NOT NULL
),

order_dish AS (
    SELECT
        o.pos_store_id AS shop_id,
        o.store_code,
        o.pos_id,
        o.dish_code,
        MAX(o.dish_name) AS order_dish_name,
        d.dish_unicode,

        SUM(
            CAST(NVL(o.quantity, 0) AS DOUBLE) * CAST(NVL(o.dish_price, 0) AS DOUBLE)
        ) AS dynamic_origin_money

    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN dynamic_dish td
      ON o.pos_store_id = td.shop_id
     AND o.dish_code = td.dish_code
    WHERE o.ds = '20260518'
      AND d.dish_unicode IN (
          '1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472','1003931','1016682',
          '1016692','1017220','1009061','1020016','1017172','1015753','1015761','1014370','1014613','1010274',
          '1014221','1014220','1004215','1019688','1019710','1016901','1016900','1016903','1016902','1017859',
          '1017858','1003923','1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
          '78526'
      )
    GROUP BY
        o.pos_store_id,
        o.store_code,
        o.pos_id,
        o.dish_code,
        d.dish_unicode
),

bill AS (
    SELECT
        pos_id,
        SUM(CAST(NVL(promotion_money, 0) AS DOUBLE)) AS bill_promotion_money
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE ds = '20260518'
      AND pay_status = '2'
    GROUP BY
        pos_id
),

dish_bill AS (
    SELECT
        o.shop_id,
        o.store_code,
        o.pos_id,
        o.dish_code,
        o.dish_unicode,
        o.dynamic_origin_money,
        COALESCE(b.bill_promotion_money, 0) AS bill_promotion_money
    FROM order_dish o
    INNER JOIN bill b
      ON o.pos_id = b.pos_id
),

bill_dynamic_total AS (
    SELECT
        shop_id,
        pos_id,
        SUM(dynamic_origin_money) AS bill_dynamic_origin_money
    FROM dish_bill
    GROUP BY
        shop_id,
        pos_id
),

dish_promotion_alloc AS (
    SELECT
        db.shop_id,
        db.store_code,
        db.dish_code,
        db.dish_unicode,

        SUM(db.dynamic_origin_money) AS dynamic_origin_money,
        SUM(
            CASE
                WHEN COALESCE(t.bill_dynamic_origin_money, 0) = 0 THEN 0
                ELSE db.bill_promotion_money * db.dynamic_origin_money / t.bill_dynamic_origin_money
            END
        ) AS dynamic_promotion_money

    FROM dish_bill db
    LEFT JOIN bill_dynamic_total t
      ON db.shop_id = t.shop_id
     AND db.pos_id = t.pos_id
    GROUP BY
        db.shop_id,
        db.store_code,
        db.dish_code,
        db.dish_unicode
)

SELECT
    dd.shop_id,
    dd.shop_name,
    dd.shop_code,
    dd.dish_code,
    dd.dish_name,
    dd.dynamic_start_time,
    dd.sell_num,
    dd.dish_num,
    p.dish_unicode,

    COALESCE(dd.sell_num, 0) AS dynamic_sale_qty,

    CASE
        WHEN COALESCE(dd.sell_num, 0) = 0 THEN 0
        ELSE COALESCE(p.dynamic_origin_money, 0) / dd.sell_num
    END AS unit_origin_money,

    COALESCE(p.dynamic_origin_money, 0) AS dynamic_origin_money,
    COALESCE(p.dynamic_promotion_money, 0) AS dynamic_promotion_money,

    SUM(COALESCE(p.dynamic_promotion_money, 0)) 
        OVER(PARTITION BY dd.shop_id) AS shop_dynamic_total_promotion_money

FROM dynamic_dish dd
LEFT JOIN dish_promotion_alloc p
  ON dd.shop_id = p.shop_id
 AND dd.dish_code = p.dish_code
WHERE dd.shop_id = 'C133527B74000000A60000000016E000'
ORDER BY
    dd.shop_id,
    dd.dish_code
    ;



SELECT
  id,
  task_shop_id,
  task_code,
  shop_id,
  shop_name,
  shop_code,
  dish_code,
  dish_name,
  dish_standard_code,
  dish_standard_name,
  dynamic_start_time,
  dynamic_end_time,
  recommend_num,
  sell_num,
  dish_num,
  reason,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  ds
 FROM udi.src_chain_scm_stock_task_dynamic_record_df
 WHERE ds = '20260518' 
 AND shop_id = 'C133527B74000000A60000000016E000'
 AND REPLACE(SUBSTR(dynamic_start_time,1,10),'-','') = '20260518'
 ;
--8


SELECT
  pos_id,
  store_code,
  store_name,
  open_time,
  bill_time,
  clear_time,
  busi_date,
  create_time,
  modify_time,
  ts,
  bill_no,
  mbr_id,
  store_nickname,
  bill_status,
  pay_status,
  combine_status,
  daily_status,
  sales_mode,
  bill_remark,
  table_no,
  parent_id,
  table_split_no,
  account_emp_id,
  account_emp_name,
  discount_emp_id,
  discount_emp_name,
  stand_emp_id,
  stand_emp_name,
  time_region,
  time_slot,
  is_area_room,
  is_empl_dining,
  is_ustu_discount,
  is_free_charge,
  is_discount,
  is_give,
  is_aa,
  coupon_discount,
  code_discount,
  discount_rate,
  bak1,
  busi_table_cou,
  person_cou,
  small_powder_cou,
  bill_money,
  bill_origin_money,
  account_money,
  allowance_money,
  coupon_money,
  coupon_use_money,
  discount_money,
  dish_money,
  free_charge_money,
  gift_card_money,
  gift_dish_money,
  ignore_money,
  points_money,
  reduce_money,
  retreat_dish_money,
  service_money,
  goods_money,
  receivable_money,
  actual_bill_money,
  store_type,
  etl_time,
  stu_discount_name,
  stu_discount_money,
  stu_coupon_discount,
  opposite_account,
  schedule_name,
  discount_reason,
  table_money,
  taxation_money,
  is_take_out_table,
  is_parenting,
  pay_miscellaneous,
  is_ustu_vip_discount,
  student_money,
  promotion_money,
  purchase_money,
  free_benefit_money,
  main_waiter_id,
  main_waiter_name,
  tax_money,
  discount_service_money,
  service_discount_amt,
  ds
 FROM edw_prd.dwd_trd_pos_bill_di
 WHERE ds = '20260518' 
    AND store_code IN (
    '120441',
    '131225',
    '100692',
    '100995',
    '135097'
    )
 ;





SELECT
  shop_id,
  dish_unicode,
  dish_code,
  dish_name,
  etl_date,
  SUM(sale_money) AS sale_money,
  SUM(pay_money) AS pay_money,
  SUM(sale_money) - SUM(pay_money) AS promotion_money,
  ds
FROM udi.ods_pos_rep_dish_sale_shop_df
WHERE ds = '20260518'
  AND shop_id IN (
    'C133527B74000000A60000000016E000',
    '49E73CB00FC64452000163E32A49200E',
    'C133532EFC000000A60000000016E000',
    '6C48433B70A98302000163E32A492048',
    '683D24F9C82DB5DB000163E32A492010'
  )
  AND etl_date = '20260518'
  AND dish_unicode IN (
    '1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472','1003931','1016682',
    '1016692','1017220','1009061','1020016','1017172','1015753','1015761','1014370','1014613','1010274',
    '1014221','1014220','1004215','1019688','1019710','1016901','1016900','1016903','1016902','1017859',
    '1017858','1003923','1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
    '78526'
  )
GROUP BY
  shop_id,
  dish_unicode,
  dish_code,
  ds,
  etl_date,
  dish_name
ORDER BY
  shop_id,
  dish_unicode
  ;





SELECT
  shop_id,
  dish_id,
  dish_name,
  dish_code,
  dish_parent_class,
  dish_class_id,
  dish_class_name,
  dish_class_code,
  dish_type,
  standard_name,
  unit,
  dish_price,
  sale_quantity,
  sale_money,
  retreat_quantity,
  retreat_money,
  gift_quantity,
  gift_money,
  free_quantity,
  free_money,
  pay_quantity,
  pay_money,
  busi_date,
  avg_bill_discount_money,
  ignore_money,
  gift_card_money,
  dish_discount_money,
  shop_table_num,
  sale_product_money,
  tax,
  net,
  dish_rate,
  exchange_rate,
  ts,
  create_time,
  sale_status,
  dr,
  is_mainland,
  coupon_quantity,
  coupon_money,
  etl_flag,
  dish_unicode,
  ds
 FROM udi.ods_pos_rep_dish_sale_shop_df
 WHERE ds = '20260518' 
 AND shop_id IN ('C133527B74000000A60000000016E000',
    '49E73CB00FC64452000163E32A49200E',
    'C133527B74000000A60000000016E000',
    'C133532EFC000000A60000000016E000',
    '6C48433B70A98302000163E32A492048',
    '683D24F9C82DB5DB000163E32A492010')
AND dish_unicode IN (
  '1003921','1003927','1003928','1009060','1009059','1010714','1009126','1011472','1003931','1016682',
  '1016692','1017220','1009061','1020016','1017172','1015753','1015761','1014370','1014613','1010274',
  '1014221','1014220','1004215','1019688','1019710','1016901','1016900','1016903','1016902','1017859',
  '1017858','1003923','1003926','1003930','1003929','1009306','1009310','1009311','1009307','1009308',
  '78526'
)
 ;



SELECT
  id,
  shop_id,
  dish_code,
  material_code,
  material_name,
  before_review_data,
  after_review_data,
  loss_rate,
  receive_loss,
  process_loss,
  production_loss,
  loss_reason,
  dr,
  created_by,
  created_time,
  updated_by,
  updated_time,
  ds
 FROM udi.ods_chain_pro_dish_loss_record_df
 WHERE ds = '20260518' 
 ;


    SELECT
        dish_code,
        material_code,
        shop_id,
        CAST(loss_rate AS DOUBLE) AS loss_rate,
        ds,
        updated_time,
        created_time,
        id,
        ROW_NUMBER() OVER (
            PARTITION BY dish_code, material_code
            ORDER BY ds DESC, updated_time DESC, created_time DESC, id DESC
        ) AS rn
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
      AND dr = 'N'
      AND material_code = '1000538'
      --AND shop_id IN ('49E73CB00FC64452000163E32A49200E','C133527B74000000A60000000016E000')
      AND loss_rate IS NOT NULL
      ;



SELECT
  actors,
  city_name,
  name,
  show_time,
  show_status,
  venue,
  ds
 FROM alg_prd.ods_algo_showinfo_df
 WHERE ds = '20260308' 
 ;

SELECT
  id,
  type,
  keyword,
  context,
  province,
  city,
  address,
  occurrence_date,
  shop_id,
  create_time,
  ds
 FROM alg_prd.ads_jxc_scm_shop_intelligence_df
 WHERE ds = '20260512' 
 ;



    SELECT
        COALESCE(a.store_code, '__UNKNOWN__') AS store_code,
        --NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
		a.dish_unicode,
        a.dish_name,
        a.ds AS biz_date,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    WHERE a.model = 'final'
      AND a.ds > '${bizdate}'
      AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
      AND NVL(a.forecast_qty, 0) >= 0
      AND store_code = '131225'
    GROUP BY
        COALESCE(a.store_code, '__UNKNOWN__'),
		--NVL(m1.pos_store_id, m2.pos_store_id),
		a.dish_unicode,
        a.dish_name,
        a.ds
        ;



    SELECT
        store_code,
		pos_store_id,
        dish_unicode
    FROM (
        SELECT
            store_code,
			pos_store_id,
            dish_unicode,
            is_sale,
            is_delete,
            ROW_NUMBER() OVER (
                PARTITION BY pos_store_id, dish_unicode
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND material_code = '1000538'
          AND pos_store_id = '683D24F9C82DB5DB000163E32A492010'
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
      ;


SELECT
  pos_store_id,
  dish_unicode,
  sale_quantity,
  ds
 FROM argo_2.dwd_forecast_dish_basedata_df
 WHERE ds <= '20260511'
    AND ds >= '20260401'
    AND dish_unicode IN ( '1010714',
'1009126',
'1011472', '1009059')
    AND pos_store_id = 'C133532EFC000000A60000000016E000'
;


    SELECT
        o.pos_store_id,
        d.dish_unicode,
        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM edw_prd.dwd_trd_order_di o
    JOIN (
        SELECT
            mdm_dish_id,
            dish_unicode,
            ds
        FROM cmdm.dim_itm_dish
        WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
          AND ds <= '${bizdate}'
          AND dish_unicode IS NOT NULL
    ) d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND o.ds <= '${bizdate}'
      AND o.pos_store_id = 'C133532EFC000000A60000000016E000'
    GROUP BY
        o.pos_store_id,
        d.dish_unicode
    HAVING SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) > 0
    ;





WITH org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216', '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

base_event AS (
    SELECT
        s.store_code,
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20250506' AND '20250510'
      AND s.create_time IS NOT NULL
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) = 'C133527B74000000A60000000016E000'
),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        TO_CHAR(local_create_time, 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,
        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
    WHERE TO_CHAR(local_create_time, 'yyyymmdd') BETWEEN '20250505' AND '20250510'
),

sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY pos_store_id, dish_code, biz_date, grp_id
),

sellout_hour_detail AS (
    SELECT pos_store_id, store_name, biz_date, 0 AS hour_of_day, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 59   AND sellout_end_min >= 0
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 119  AND sellout_end_min >= 60
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 179  AND sellout_end_min >= 120
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 239  AND sellout_end_min >= 180
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 299  AND sellout_end_min >= 240
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 359  AND sellout_end_min >= 300
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 419  AND sellout_end_min >= 360
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 479  AND sellout_end_min >= 420
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 539  AND sellout_end_min >= 480
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 599  AND sellout_end_min >= 540
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 659 AND sellout_end_min >= 600
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 719 AND sellout_end_min >= 660
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 779 AND sellout_end_min >= 720
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 839 AND sellout_end_min >= 780
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 899 AND sellout_end_min >= 840
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 959 AND sellout_end_min >= 900
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1019 AND sellout_end_min >= 960
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1079 AND sellout_end_min >= 1020
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1139 AND sellout_end_min >= 1080
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1199 AND sellout_end_min >= 1140
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1259 AND sellout_end_min >= 1200
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1319 AND sellout_end_min >= 1260
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1379 AND sellout_end_min >= 1320
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1439 AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS sellout_cnt
    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        COALESCE(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
)

SELECT
    CONCAT(CAST(hour_of_day AS STRING), '点') AS `时间范围（小时）`,
    sellout_cnt AS `沽清数量（单店下日-菜-小时计数）`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE sellout_cnt / total_sellout_cnt * 100 END, 2) AS `时段占比`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE cumulative_sellout_cnt / total_sellout_cnt * 100 END, 2) AS `累计占比`
FROM ratio_result
ORDER BY hour_of_day;







WITH dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20250310' AND '20260510'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    where store_name = '北京二十二店'
    GROUP BY
        store_name,
        dish_code,
        standard_name
)

,

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date,1,13),'-','') as busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0))  AS pay_quantity,
        SUM(NVL(pay_money, 0))     AS pay_money,
        SUM(NVL(sale_quantity, 0)) AS sale_quantity,
        SUM(NVL(sale_money, 0))    AS sale_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds ='20250510' 
    --and ds <= '20260505' 
    and REPLACE(SUBSTR(busi_date,1,13),'-','') BETWEEN '20250506' AND '20250510'
      --AND busi_date BETWEEN '20260501' AND '20260505'
      AND shop_id = 'C133527B74000000A60000000016E000'
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,
        s.sale_quantity,
        s.sale_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN 'standard'
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN 'dish_half'
            ELSE 'missing'
        END AS cost_match_type
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

daily_agg AS (
    SELECT
        busi_date,

        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(sale_quantity) AS sale_quantity,
        SUM(sale_money) AS sale_money,

        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        COUNT(DISTINCT dish_code) AS dish_cnt,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_money ELSE 0 END) AS missing_cost_pay_money,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_quantity ELSE 0 END) AS missing_cost_pay_quantity
    FROM sale_with_cost
    GROUP BY busi_date
)

SELECT
    busi_date,

    pay_quantity,
    pay_money,
    sale_quantity,
    sale_money,

    total_cost,
    gross_profit_money,
    gross_profit_rate,

    dish_cnt,
    missing_cost_pay_money,
    missing_cost_pay_quantity,

    CASE
        WHEN pay_money = 0 THEN NULL
        ELSE ROUND(missing_cost_pay_money / pay_money, 4)
    END AS missing_cost_pay_money_rate

FROM daily_agg
ORDER BY busi_date;








WITH org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
		store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)

SELECT 
        s.store_code,
        o.store_name,
        s.ds,
        SUM(s.real_qty) AS real_qty
FROM alg_prd.ods_forecast_sale_table_basedata_di s
LEFT JOIN (
    SELECT
        store_code,
        MAX(store_name) AS store_name
    FROM org_mapping
    GROUP BY store_code
) o
  ON s.store_code = o.store_code
WHERE ds >= 20260420
AND ds <= 20260524
AND s.store_code IN (
    '112232',
'100692',
'114891',
'100995',
'105406',
'107515',
'114891',
'115126',
'117049',
'119319',
'120441',
'131225',
'135097',
'135121',
'108786',
'113966',
'134524',
'118215',
'102836',
'106767',
'103014',
'118235',
'120601',
'100668',
'122463',
'124140',
'133921',
'130113',
'106534',
'109623',
'108056',
'109805',
'101139',
'135632'
)
GROUP BY s.store_code, s.ds, o.store_name
;


WITH dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date,1,13),'-','') as busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0))  AS pay_quantity,
        SUM(NVL(pay_money, 0))     AS pay_money,
        SUM(NVL(sale_quantity, 0)) AS sale_quantity,
        SUM(NVL(sale_money, 0))    AS sale_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds ='20260507' 
      AND REPLACE(SUBSTR(busi_date,1,13),'-','') BETWEEN '20260420' AND '20260507'
      AND shop_name LIKE '%北京%'
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,
        s.sale_quantity,
        s.sale_money
    FROM sale_detail s
),

daily_agg AS (
    SELECT
        busi_date,
        shop_name,
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(sale_quantity) AS sale_quantity,
        SUM(sale_money) AS sale_money
    FROM sale_with_cost
    GROUP BY busi_date, shop_name
)

SELECT
    busi_date,
    shop_name,
    pay_quantity,
    pay_money,
    sale_quantity,
    sale_money

FROM daily_agg
ORDER BY busi_date;




SELECT
  calc_date,
  store_code,
  shop_id,
  material_code,
  city_name,
  parent_category_id,
  category_id,
  spec_proportion,
  is_weekend,
  is_holiday,
  is_date_attribute,
  leading_time,
  day_diff,
  sales_days,
  inventory_level,
  is_order_day,
  is_short_sku,
  is_thaw_time,
  sell_num,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  real_inventory,
  min_target_inventory,
  max_target_inventory,
  onthewaynum,
  inventory_gap_to_min_target,
  inventory_days_by_avg_today,
  safe_day,
  max_qty,
  open_num_today,
  avg_hight_dailysales,
  avg_low_dailysales,
  high_hist_sales,
  low_hist_sales,
  max_sales,
  out_sale,
  is_inventory_trust,
  inventory_y,
  sales_inventory,
  inventory_raw,
  residue,
  receive,
  is_short_article_raw,
  fruit_order_type,
  cutoff_flag,
  spec_order_unit,
  base_unit_code,
  unit_no,
  moq,
  recommend_list_missing_flag,
  sale_out_list_missing_flag,
  order_habit_missing_flag,
  material_sale_missing_flag,
  spec_bom_missing_flag,
  recent_order_mean_4d,
  recent_order_max_4d,
  recent_order_std_4d,
  recent_order_nonzero_days_4d,
  recent_order_last1,
  recent_order_last_nonzero,
  recent_saleout_mean_4d,
  recent_saleout_max_4d,
  recent_saleout_nonzero_days_4d,
  order_saleout_gap_4d,
  order_saleout_ratio_4d_clip,
  order_saleout_ratio_gt1_flag,
  order_prefer_qty_today_type,
  order_real_rate_today_type,
  material_sale_avg_7,
  material_sale_avg_14,
  material_sale_7_to_14_ratio,
  high_low_sales_gap,
  high_low_sales_ratio,
  max_sales_to_low_sales,
  max_sales_to_high_sales,
  out_sale_to_high_sales,
  out_sale_to_low_sales,
  open_num_to_max_qty,
  order_to_high_sales_ratio_4d,
  order_to_low_sales_ratio_4d,
  inventory_trust_flag,
  recent_check_flag,
  sales_inventory_missing_flag,
  inventory_any_missing_flag,
  sales_inventory_zero_real_positive_flag,
  inventory_conflict_ratio_flag,
  inventory_untrusted_flag,
  supply_total_v2,
  supply_to_avg_today,
  ontheway_to_avg_today,
  receive_to_avg_today,
  ontheway_to_inventory,
  new_material_flag_num,
  is_short_article_final,
  order_unit_code,
  order_unit_weight_num,
  order_unit_to_avg_today,
  moq_to_avg_today,
  moq_to_low_sales,
  moq_to_high_sales,
  calc_date_real_order_label,
  material_base_unit_code,
  material_base_unit_name,
  ds
 FROM argo_2_dev.ads_algo_short_shelf_items_order_df_v1
 WHERE  ds = '2026042910' 
 AND shop_id = '683D24F9C82DB5DB000163E32A492010'
 ;

SET odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS ads_algo_short_shelf_items_order_df_v1 (
    calc_date STRING COMMENT '计算日',
    store_code STRING COMMENT '门店编码',
    shop_id STRING COMMENT 'pos门店id',
    material_code STRING COMMENT '物料编码',

    city_name STRING COMMENT '城市',

    parent_category_id STRING COMMENT '一级分类编码',
    category_id STRING COMMENT '二级分类编码',
    spec_proportion STRING COMMENT '开货规格',

    is_weekend STRING COMMENT '是否周末(周末1，非周末0)',
    is_holiday STRING COMMENT '是否节假日(节假日1，非节假日0)',
    is_date_attribute STRING COMMENT '是否高峰(高峰1，低峰0)',

    leading_time INT COMMENT '备货周期',
    day_diff INT COMMENT '非日配备货天数',
    sales_days BIGINT COMMENT '售卖天数',

    inventory_level STRING COMMENT '库存水位线',
    is_order_day STRING COMMENT '今日是否开货',
    is_short_sku DOUBLE COMMENT '是否短保品',
    is_thaw_time STRING COMMENT '是否解冻品',

    sell_num DOUBLE COMMENT 'T&T+1理论出库数量',
    sell_num_avg_today DOUBLE COMMENT 'T日高低峰参考均销量',
    sell_num_avg_tomorrow DOUBLE COMMENT 'T+1日高低峰参考均销量',
    sell_num_avg_after_tomorrow DOUBLE COMMENT 'T+2日高低峰参考均销量',
    sell_num_avg_yesterday DOUBLE COMMENT 'T-1日高低峰参考均销量',

    real_inventory DOUBLE COMMENT '实时库存',
    min_target_inventory DOUBLE COMMENT '最小目标库存',
    max_target_inventory DOUBLE COMMENT '最大目标库存',
    onthewaynum DOUBLE COMMENT '非日配目标库存/在途库存数值化',
    inventory_gap_to_min_target DOUBLE COMMENT '距离最小目标库存',
    inventory_days_by_avg_today DOUBLE COMMENT '按今日均销量能卖几天',

    safe_day INT COMMENT '安全天数',
    max_qty DOUBLE COMMENT '近30天最大日出库',

    -- 精简原始字段
    open_num_today DOUBLE COMMENT '昨日开货量',
    avg_hight_dailysales DOUBLE COMMENT '高峰日均销',
    avg_low_dailysales DOUBLE COMMENT '低峰日均销',
    high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
    low_hist_sales DOUBLE COMMENT '最近一个非节假日低峰销量',
    max_sales DOUBLE COMMENT '最近一个非节假日高低峰销量最大值',
    out_sale DOUBLE COMMENT '昨日销售出库',

    is_inventory_trust INT COMMENT '库存是否可信',
    inventory_y DOUBLE COMMENT '库存是否可信或最近7天是否有盘点',
    sales_inventory DOUBLE COMMENT '销售日期初库存',
    inventory_raw DOUBLE COMMENT '上游实时库存原始值',
    residue DOUBLE COMMENT '剩余库存',
    receive DOUBLE COMMENT '今日入库；需确认10点预测时点前是否可得',

    is_short_article_raw INT COMMENT '是否超短保品',
    fruit_order_type STRING COMMENT '冷藏、短保、早截单等订货类型',
    cutoff_flag INT COMMENT '早截单标志',
    spec_order_unit STRING COMMENT '大小单位/订货单位',
    base_unit_code STRING COMMENT '基本单位代码',
    unit_no STRING COMMENT '门店近期开货单位编码',
    moq DOUBLE COMMENT '最小起订量',

    -- 缺失标识
    recommend_list_missing_flag INT COMMENT '最近四天实际下单列表缺失标识',
    sale_out_list_missing_flag INT COMMENT '最近四天实际出库列表缺失标识',
    order_habit_missing_flag INT COMMENT '下单习惯类字段整体缺失标识',
    material_sale_missing_flag INT COMMENT '物料销售情况json缺失标识',
    spec_bom_missing_flag INT COMMENT '规格/BOM字段整体缺失标识',

    -- 近4天下单/出库衍生
    recent_order_mean_4d DOUBLE COMMENT '近4天实际下单均值',
    recent_order_max_4d DOUBLE COMMENT '近4天实际下单最大值',
    recent_order_std_4d DOUBLE COMMENT '近4天实际下单标准差',
    recent_order_nonzero_days_4d BIGINT COMMENT '近4天实际下单非零天数',
    recent_order_last1 DOUBLE COMMENT 'T-1实际下单量',
    recent_order_last_nonzero DOUBLE COMMENT '近4天最近一次非零实际下单量',

    recent_saleout_mean_4d DOUBLE COMMENT '近4天实际出库均值',
    recent_saleout_max_4d DOUBLE COMMENT '近4天实际出库最大值',
    recent_saleout_nonzero_days_4d BIGINT COMMENT '近4天实际出库非零天数',

    order_saleout_gap_4d DOUBLE COMMENT '近4天下单量减出库量',
    order_saleout_ratio_4d_clip DOUBLE COMMENT '近4天出库量/下单量，截尾到0-3',
    order_saleout_ratio_gt1_flag INT COMMENT '近4天出库量/下单量是否大于1',

    -- 订单习惯 / 物料销售
    order_prefer_qty_today_type DOUBLE COMMENT '按当天工作日/非工作日匹配的偏好下单数',
    order_real_rate_today_type DOUBLE COMMENT '按当天工作日/非工作日匹配的下单习惯占比',
    material_sale_avg_7 DOUBLE COMMENT '物料7日均销',
    material_sale_avg_14 DOUBLE COMMENT '物料14日均销',
    material_sale_7_to_14_ratio DOUBLE COMMENT '物料7日均销/14日均销',

    -- 销售能力
    high_low_sales_gap DOUBLE COMMENT '高峰日均销-低峰日均销',
    high_low_sales_ratio DOUBLE COMMENT '高峰日均销/低峰日均销',
    max_sales_to_low_sales DOUBLE COMMENT '最大历史销量/低峰日均销',
    max_sales_to_high_sales DOUBLE COMMENT '最大历史销量/高峰日均销',
    out_sale_to_high_sales DOUBLE COMMENT '昨日销售出库/高峰日均销',
    out_sale_to_low_sales DOUBLE COMMENT '昨日销售出库/低峰日均销',
    open_num_to_max_qty DOUBLE COMMENT '昨日开货量/近30天最大日出库',
    order_to_high_sales_ratio_4d DOUBLE COMMENT '近4天实际下单均值/高峰日均销',
    order_to_low_sales_ratio_4d DOUBLE COMMENT '近4天实际下单均值/低峰日均销',

    -- 库存可信度 / 供给压力
    inventory_trust_flag INT COMMENT '库存可信标识',
    recent_check_flag INT COMMENT '近期盘点或库存可信标识',
    sales_inventory_missing_flag INT COMMENT '销售日期初库存缺失标识',
    inventory_any_missing_flag INT COMMENT '库存相关字段任一缺失标识',
    sales_inventory_zero_real_positive_flag INT COMMENT '销售日期初库存为0但实时库存大于0标识',
    inventory_conflict_ratio_flag INT COMMENT '销售库存与实时库存差异比例异常标识',
    inventory_untrusted_flag INT COMMENT '库存不可信标识',
    supply_total_v2 DOUBLE COMMENT '真实库存+在途+今日入库合计',
    supply_to_avg_today DOUBLE COMMENT '供给合计/今日参考均销',
    ontheway_to_avg_today DOUBLE COMMENT '在途库存/今日参考均销',
    receive_to_avg_today DOUBLE COMMENT '今日入库/今日参考均销',
    ontheway_to_inventory DOUBLE COMMENT '在途库存/实时库存',

    -- 物料状态 / 规格单位
    new_material_flag_num INT COMMENT '新品标识数值化',
    is_short_article_final INT COMMENT '短保标识融合字段',
    order_unit_code STRING COMMENT '近期开货单位编码解析值',
    order_unit_weight_num DOUBLE COMMENT '近期开货单位换算比例',
    order_unit_to_avg_today DOUBLE COMMENT '近期开货单位换算比例/今日参考均销',
    moq_to_avg_today DOUBLE COMMENT 'MOQ/今日参考均销',
    moq_to_low_sales DOUBLE COMMENT 'MOQ/低峰日均销',
    moq_to_high_sales DOUBLE COMMENT 'MOQ/高峰日均销',

    calc_date_real_order_label DOUBLE COMMENT '实际下单量(label)',
    material_base_unit_code STRING COMMENT '基本单位编码',
    material_base_unit_name STRING COMMENT '基本单位'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='短保品订货量训练数据v1'
);




WITH dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND '20260505'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
),

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    where store_name = '北京二十二店'
    GROUP BY
        store_name,
        dish_code,
        standard_name
)

,

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date,1,13),'-','') as busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0))  AS pay_quantity,
        SUM(NVL(pay_money, 0))     AS pay_money,
        SUM(NVL(sale_quantity, 0)) AS sale_quantity,
        SUM(NVL(sale_money, 0))    AS sale_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds ='20260505' 
    --and ds <= '20260505' 
    and REPLACE(SUBSTR(busi_date,1,13),'-','') BETWEEN '20260501' AND '20260505'
      --AND busi_date BETWEEN '20260501' AND '20260505'
      AND shop_id = 'C133527B74000000A60000000016E000'
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,
        s.sale_quantity,
        s.sale_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN 'standard'
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN 'dish_half'
            ELSE 'missing'
        END AS cost_match_type
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
)

,

daily_agg AS (
    SELECT
        busi_date,

        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(sale_quantity) AS sale_quantity,
        SUM(sale_money) AS sale_money,

        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        COUNT(DISTINCT dish_code) AS dish_cnt,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_money ELSE 0 END) AS missing_cost_pay_money,
        SUM(CASE WHEN cost_match_type = 'missing' THEN pay_quantity ELSE 0 END) AS missing_cost_pay_quantity
    FROM sale_with_cost
    GROUP BY busi_date
)

SELECT
    busi_date,

    pay_quantity,
    pay_money,
    sale_quantity,
    sale_money,

    total_cost,
    gross_profit_money,
    gross_profit_rate,

    dish_cnt,
    missing_cost_pay_money,
    missing_cost_pay_quantity,

    CASE
        WHEN pay_money = 0 THEN NULL
        ELSE ROUND(missing_cost_pay_money / pay_money, 4)
    END AS missing_cost_pay_money_rate

FROM daily_agg
ORDER BY busi_date;










WITH org_mapping_dedup AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216', '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

base_event AS (
    SELECT
        s.store_code,
        COALESCE(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        COALESCE(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,
        s.create_time AS local_create_time,
        s.cancle_time AS local_cancel_time
    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping_dedup m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping_dedup m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20250501' AND '20250505'
      AND s.create_time IS NOT NULL
      AND COALESCE(m1.pos_store_id, m2.pos_store_id) = 'C133527B74000000A60000000016E000'
),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        TO_CHAR(local_create_time, 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(local_create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(local_create_time AS STRING), 15, 2) AS BIGINT) AS sellout_start_min,
        CASE
            WHEN local_cancel_time IS NULL THEN 1439
            WHEN TO_CHAR(local_cancel_time, 'yyyymmdd') > TO_CHAR(local_create_time, 'yyyymmdd') THEN 1439
            ELSE LEAST(
                1439,
                CAST(SUBSTR(CAST(local_cancel_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(local_cancel_time AS STRING), 15, 2) AS BIGINT)
            )
        END AS sellout_end_min
    FROM base_event
    WHERE TO_CHAR(local_create_time, 'yyyymmdd') BETWEEN '20250501' AND '20250505'
),

sellout_event_clean AS (
    SELECT *
    FROM sellout_event_valid
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1
            WHEN sellout_start_min <= LAG(sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1 THEN 0
            ELSE 1
        END AS new_group_flag
    FROM sellout_event_clean e
),

sellout_event_grouped AS (
    SELECT
        *,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY pos_store_id, dish_code, biz_date, grp_id
),

sellout_hour_detail AS (
    SELECT pos_store_id, store_name, biz_date, 0 AS hour_of_day, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 59   AND sellout_end_min >= 0
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 119  AND sellout_end_min >= 60
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 179  AND sellout_end_min >= 120
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 239  AND sellout_end_min >= 180
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 299  AND sellout_end_min >= 240
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 359  AND sellout_end_min >= 300
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 419  AND sellout_end_min >= 360
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 479  AND sellout_end_min >= 420
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 539  AND sellout_end_min >= 480
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 599  AND sellout_end_min >= 540
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 659 AND sellout_end_min >= 600
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 719 AND sellout_end_min >= 660
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 779 AND sellout_end_min >= 720
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 839 AND sellout_end_min >= 780
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 899 AND sellout_end_min >= 840
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 959 AND sellout_end_min >= 900
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1019 AND sellout_end_min >= 960
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1079 AND sellout_end_min >= 1020
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1139 AND sellout_end_min >= 1080
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1199 AND sellout_end_min >= 1140
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1259 AND sellout_end_min >= 1200
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1319 AND sellout_end_min >= 1260
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1379 AND sellout_end_min >= 1320
    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name FROM sellout_window WHERE sellout_start_min <= 1439 AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,
        COUNT(DISTINCT CONCAT(pos_store_id, '_', biz_date, '_', dish_code)) AS sellout_cnt
    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        COALESCE(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
)

SELECT
    CONCAT(CAST(hour_of_day AS STRING), '点') AS `时间范围（小时）`,
    sellout_cnt AS `沽清数量（单店下日-菜-小时计数）`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE sellout_cnt / total_sellout_cnt * 100 END, 2) AS `时段占比`,
    ROUND(CASE WHEN total_sellout_cnt = 0 THEN 0 ELSE cumulative_sellout_cnt / total_sellout_cnt * 100 END, 2) AS `累计占比`
FROM ratio_result
ORDER BY hour_of_day;


WITH org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    -- explicit：明确部位/拼盘
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL

    -- substitute：可替代主部位
    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL

    -- other：其他鲜切部位
    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216',  '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

sellout_event_raw AS (
    SELECT
        s.store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        NVL(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,

        TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,

        -- 0-23点展示口径：不剔除22点以后
        (
            CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
        ) AS sellout_start_min,

        -- 0-23点展示口径：结束时间最大截到23:59，也就是1439分钟
        CASE
            WHEN s.cancle_time IS NULL THEN 1439

            WHEN TO_CHAR(DATEADD(s.cancle_time, -8, 'hh'), 'yyyymmdd')
                 > TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
            THEN 1439

            ELSE
                CASE
                    WHEN (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    ) > 1439
                    THEN 1439
                    ELSE (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    )
                END
        END AS sellout_end_min

    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20260501' AND '20260505'
      AND s.create_time IS NOT NULL
      AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
          BETWEEN '20260501' AND '20260505'
      AND NVL(m1.pos_store_id, m2.pos_store_id)
          = 'C133527B74000000A60000000016E000'
),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,
        sellout_start_min,
        sellout_end_min
    FROM sellout_event_raw
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(e.sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1

            WHEN sellout_start_min <= LAG(e.sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1
            THEN 0

            ELSE 1
        END AS new_group_flag
    FROM sellout_event_valid e
),

sellout_event_grouped AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,
        sellout_start_min,
        sellout_end_min,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    -- 合并同一天、同门店、同菜品重叠或相邻的沽清区间
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_code,
        biz_date,
        grp_id
),

sellout_hour_detail AS (
    -- ODPS普通JOIN不支持非等值JOIN条件，所以这里不用JOIN展开小时，直接UNION ALL拆0-23点

    SELECT
        pos_store_id,
        store_name,
        biz_date,
        0 AS hour_of_day,
        dish_code,
        dish_name,
        sellout_start_min,
        sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 59
      AND sellout_end_min >= 0

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 119
      AND sellout_end_min >= 60

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 179
      AND sellout_end_min >= 120

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 239
      AND sellout_end_min >= 180

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 299
      AND sellout_end_min >= 240

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 359
      AND sellout_end_min >= 300

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 419
      AND sellout_end_min >= 360

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 479
      AND sellout_end_min >= 420

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 539
      AND sellout_end_min >= 480

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 599
      AND sellout_end_min >= 540

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 659
      AND sellout_end_min >= 600

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 719
      AND sellout_end_min >= 660

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 779
      AND sellout_end_min >= 720

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 839
      AND sellout_end_min >= 780

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 899
      AND sellout_end_min >= 840

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 959
      AND sellout_end_min >= 900

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1019
      AND sellout_end_min >= 960

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1079
      AND sellout_end_min >= 1020

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1139
      AND sellout_end_min >= 1080

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1199
      AND sellout_end_min >= 1140

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1259
      AND sellout_end_min >= 1200

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1319
      AND sellout_end_min >= 1260

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1379
      AND sellout_end_min >= 1320

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1439
      AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,

        -- 推荐口径：同一天同一菜同一小时只算一次
        COUNT(DISTINCT CONCAT(biz_date, '_', dish_code)) AS sellout_cnt

        -- 如果你要按窗口条数算，替换为：
        -- COUNT(*) AS sellout_cnt

    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        NVL(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
)

SELECT
    CONCAT(CAST(hour_of_day AS STRING), '点') AS `时间范围（小时）`,

    sellout_cnt AS `沽清数量（门店、菜计数）`,

    ROUND(
        CASE
            WHEN total_sellout_cnt = 0 THEN 0
            ELSE sellout_cnt / total_sellout_cnt * 100
        END
    , 2) AS `时段占比`,

    ROUND(
        CASE
            WHEN total_sellout_cnt = 0 THEN 0
            ELSE cumulative_sellout_cnt / total_sellout_cnt * 100
        END
    , 2) AS `累计占比`

FROM ratio_result
ORDER BY hour_of_day;


WITH org_mapping AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

target_dish AS (
    SELECT '90001866' AS dish_code, '鲜切吊龙' AS dish_name UNION ALL
    SELECT '90001871', '鲜切嫩肉' UNION ALL
    SELECT '90001872', '鲜切肥胼' UNION ALL
    SELECT '90004293', '臻选鲜切牛肥胼' UNION ALL
    SELECT '90004294', '精选鲜切牛吊龙' UNION ALL
    SELECT '90004875', '臻选鲜切牛三拼' UNION ALL
    SELECT '90004338', '畅享鲜切牛三拼' UNION ALL
    SELECT '90005387', '尊萃鲜切牛三拼' UNION ALL
    SELECT '90001875', '一次吃全牛肉拼盘' UNION ALL

    SELECT '90007851', '鲜切肥牛' UNION ALL
    SELECT '90007856', '窝蛋鲜牛肉' UNION ALL
    SELECT '90008060', '木姜子鲜牛肉' UNION ALL
    SELECT '90004292', '优选鲜切嫩牛肉' UNION ALL
    SELECT '90008018', '双椒鲜牛肉' UNION ALL
    SELECT '90007409', '孜然鲜切牛肉' UNION ALL
    SELECT '90007424', '沙姜鲜切牛肉' UNION ALL
    SELECT '90004669', '烤鲜牛肉串' UNION ALL
    SELECT '90002013', '鲜牛肉丸' UNION ALL
    SELECT '90002014', '鲜牛筋丸' UNION ALL
    SELECT '90009342', '现煎鲜牛肉饼汉堡' UNION ALL
    SELECT '90009343', '现煎鲜牛肉饼汉堡儿童餐' UNION ALL
    SELECT '90007904', '现炖牛肉鲜蔬料理' UNION ALL
    SELECT '90007905', '珍味心肝鲜蔬料理' UNION ALL
    SELECT '90008392', '牛肉燕麦鲜蔬料理' UNION ALL

    SELECT '90001868', '鲜切匙肉' UNION ALL
    SELECT '90001870', '鲜切匙柄' UNION ALL
    SELECT '90001874', '鲜切牛花趾' UNION ALL
    SELECT '90001873', '精选鲜切牛雪花' UNION ALL
    SELECT '90004495', '臻选鲜切牛雪花' UNION ALL
    SELECT '90004499', '臻选鲜切牛匙柄' UNION ALL
    SELECT '90004500', '臻选鲜切牛匙肉' UNION ALL
    SELECT '90004496', '臻选鲜切牛花趾' UNION ALL
    SELECT '90004497', '臻选鲜切胸口朥' UNION ALL
    SELECT '70001216',  '鲜切胸口朥'
),

hour_dim AS (
    SELECT 0 AS hour_of_day UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
    UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19
    UNION ALL SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23
),

sellout_event_raw AS (
    SELECT
        s.store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        NVL(m1.store_name, m2.store_name) AS store_name,
        s.dish_code,
        t.dish_name,

        TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,

        -- 展示口径：0-23点都保留，不再剔除22点以后
        (
            CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
        ) AS sellout_start_min,

        -- 展示口径：结束时间最大截到23:59，即1439
        CASE
            WHEN s.cancle_time IS NULL THEN 1439

            WHEN TO_CHAR(DATEADD(s.cancle_time, -8, 'hh'), 'yyyymmdd')
                 > TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
            THEN 1439

            ELSE
                CASE
                    WHEN (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    ) > 1439
                    THEN 1439
                    ELSE (
                        CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                        + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                    )
                END
        END AS sellout_end_min

    FROM uds.ads_itm_sell_out_increase_di s
    LEFT JOIN org_mapping m1
      ON s.store_code = m1.store_code
    LEFT JOIN org_mapping m2
      ON s.store_code = m2.store_old_code
    JOIN target_dish t
      ON s.dish_code = t.dish_code
    WHERE s.ds BETWEEN '20250501' AND '20250505'
      AND s.create_time IS NOT NULL
      AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
          BETWEEN '20250501' AND '20250505'
      AND NVL(m1.pos_store_id, m2.pos_store_id)
          = 'C133527B74000000A60000000016E000'
),

sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,
        sellout_start_min,
        sellout_end_min
    FROM sellout_event_raw
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min
),

sellout_event_tagged AS (
    SELECT
        e.*,
        CASE
            WHEN LAG(e.sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) IS NULL THEN 1

            WHEN sellout_start_min <= LAG(e.sellout_end_min) OVER (
                PARTITION BY pos_store_id, dish_code, biz_date
                ORDER BY sellout_start_min, sellout_end_min
            ) + 1
            THEN 0

            ELSE 1
        END AS new_group_flag
    FROM sellout_event_valid e
),

sellout_event_grouped AS (
    SELECT
        store_code,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        biz_date,
        sellout_start_min,
        sellout_end_min,
        SUM(new_group_flag) OVER (
            PARTITION BY pos_store_id, dish_code, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),

sellout_window AS (
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        dish_code,
        MAX(dish_name) AS dish_name,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_code,
        biz_date,
        grp_id
),

sellout_hour_detail AS (
    SELECT
        pos_store_id,
        store_name,
        biz_date,
        0 AS hour_of_day,
        dish_code,
        dish_name,
        sellout_start_min,
        sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 59
      AND sellout_end_min >= 0

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 1, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 119
      AND sellout_end_min >= 60

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 2, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 179
      AND sellout_end_min >= 120

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 3, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 239
      AND sellout_end_min >= 180

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 4, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 299
      AND sellout_end_min >= 240

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 5, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 359
      AND sellout_end_min >= 300

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 6, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 419
      AND sellout_end_min >= 360

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 7, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 479
      AND sellout_end_min >= 420

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 8, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 539
      AND sellout_end_min >= 480

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 9, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 599
      AND sellout_end_min >= 540

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 10, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 659
      AND sellout_end_min >= 600

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 11, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 719
      AND sellout_end_min >= 660

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 12, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 779
      AND sellout_end_min >= 720

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 13, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 839
      AND sellout_end_min >= 780

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 14, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 899
      AND sellout_end_min >= 840

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 15, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 959
      AND sellout_end_min >= 900

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 16, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1019
      AND sellout_end_min >= 960

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 17, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1079
      AND sellout_end_min >= 1020

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 18, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1139
      AND sellout_end_min >= 1080

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 19, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1199
      AND sellout_end_min >= 1140

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 20, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1259
      AND sellout_end_min >= 1200

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 21, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1319
      AND sellout_end_min >= 1260

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 22, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1379
      AND sellout_end_min >= 1320

    UNION ALL
    SELECT pos_store_id, store_name, biz_date, 23, dish_code, dish_name, sellout_start_min, sellout_end_min
    FROM sellout_window
    WHERE sellout_start_min <= 1439
      AND sellout_end_min >= 1380
),

hour_cnt AS (
    SELECT
        hour_of_day,

        -- 同一天同一菜同一小时只算一次
        COUNT(DISTINCT CONCAT(biz_date, '_', dish_code)) AS sellout_cnt

    FROM sellout_hour_detail
    GROUP BY hour_of_day
),

hour_result AS (
    SELECT
        h.hour_of_day,
        NVL(c.sellout_cnt, 0) AS sellout_cnt
    FROM hour_dim h
    LEFT JOIN hour_cnt c
      ON h.hour_of_day = c.hour_of_day
),

ratio_result AS (
    SELECT
        hour_of_day,
        sellout_cnt,
        SUM(sellout_cnt) OVER () AS total_sellout_cnt,
        SUM(sellout_cnt) OVER (
            ORDER BY hour_of_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sellout_cnt
    FROM hour_result
)

SELECT
    CONCAT(CAST(hour_of_day AS STRING), '点') AS `时间范围（小时）`,

    sellout_cnt AS `沽清数量（门店、菜计数）`,

    ROUND(
        CASE
            WHEN total_sellout_cnt = 0 THEN 0
            ELSE sellout_cnt / total_sellout_cnt * 100
        END
    , 2) AS `时段占比`,

    ROUND(
        CASE
            WHEN total_sellout_cnt = 0 THEN 0
            ELSE cumulative_sellout_cnt / total_sellout_cnt * 100
        END
    , 2) AS `累计占比`

FROM ratio_result
ORDER BY hour_of_day;



SELECT
  store_code,
  store_name,
  pos_store_id,
  biz_date,
  scheme_code,
  scheme_name,
  peak_day_type,
  forecast_raw_total_kg,
  part_raw_unconstrained_kg,
  part_raw_constrained_kg,
  part_corr_constrained_kg,
  part_corr_constrained_kg_1,
  part_corr_constrained_kg_2,
  sellout_risk_score,
  sellout_factor,
  main_total_kg,
  other_total_kg,
  total_constrained_kg,
  delivery_ratio_1,
  delivery_ratio_2,
  tender_delta_kg,
  fat_delta_kg,
  dragon_delta_kg,
  total_cap_kg,
  total_corr_cap_kg,
  qty_1_kg,
  qty_2_kg,
  scheme_cap_gap_kg,
  is_main_capped,
  is_other_capped,
  material_base_unit_code,
  etl_time,
  ds
 FROM argo_2.ads_beef_order_plan_di
 WHERE ds = '20260519' ;
 


WITH order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,t.product_name
            ,t.total_amount
            ,t.total_amount1
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.total_amount
                        ,a.total_amount1
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num, order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num * price AS total_amount1
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                           -- AND     hh = 9
                            AND     item_status <> 'cancel'
                            GROUP BY order_code
                                    ,sap_product_code
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num * price
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                --AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
            ) t
    GROUP BY t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,t.product_name
            ,t.total_amount
            ,t.total_amount1
),

material_unit AS
(
    SELECT  DISTINCT 
            material_code
            ,material_name
            ,material_base_unit_code
            ,material_base_unit_name AS base_unit_name
            ,material_unit_code
            ,unit_denominator
            ,unit_molecule
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),

store_info AS
(
    SELECT  store_code
            ,store_old_code
            ,customer_code
            ,pos_store_id
            ,store_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)

SELECT  
        t3.store_code
        ,t3.pos_store_id
        ,t3.store_name
        ,SUBSTR(t1.create_time, 1, 10) AS create_dt
        --,t1.delivery_date
        --,t1.create_time
        --,t1.unit_no
        --,t1.unit_name AS order_unit_name
        ,t2.material_base_unit_code
        ,t2.base_unit_name
        --,t1.last_modifier_time
        ,t1.sap_product_code
        ,t1.product_name
        --,t1.total_amount

        -- 转基本单位后的数量
        ,SUM(
            CAST(
                NVL(
                    t1.total_real_ship_num_sum * t2.unit_molecule / NULLIF(t2.unit_denominator, 0),
                    0
                ) AS DOUBLE
            )
        ) AS total_real_ship_num_sum

FROM    order_item t1
LEFT JOIN material_unit t2
ON      t1.sap_product_code = t2.material_code
AND     t1.unit_no = t2.material_unit_code

LEFT JOIN store_info t3
ON      t1.customer_code = t3.customer_code
WHERE sap_product_code = '1000538'
    AND t1.create_time >= '2026-04-13 00:00:00'
    AND t3.store_code IN (
    '131225',
    '120441',
    '100692'
)
 GROUP BY t3.store_code
        ,t3.pos_store_id
        ,t3.store_name
        ,SUBSTR(t1.create_time, 1, 10)
        ,t1.sap_product_code
        ,t1.product_name
        ,t2.material_base_unit_code
        ,t2.base_unit_name
ORDER BY t3.store_code
        ,create_dt   
;



    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds = '20260428'
      AND dish_unicode IS NOT NULL
      ;


drop table if exists uat.tangshi_single_linshi_0413;
CREATE TABLE IF NOT EXISTS uat.tangshi_single_linshi_0413  lifecycle 7 as 
WITH online_model_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20251201'
      AND forecast_date = REPLACE(CAST(DATE_SUB(TO_DATE(ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
),
actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds,
            dish_name,
            dish_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
            ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds
),
table1 AS (
    SELECT
        a.ds AS adb_time,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity AS rel_qty,
        NVL(b.forecast_qty, 0) AS for_qty
    FROM actual_sales_data a
    LEFT JOIN online_model_forecast b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.forecast_date
    WHERE a.ds >= '20260101'
      AND a.ds <= '20260427'
)
SELECT * from table1;


SELECT
    adb_time,
    SUM(ABS(rel_qty - for_qty)) / SUM(rel_qty) AS `综合偏差`,
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for_qty) > 5
            AND ABS(rel_qty - for_qty) / rel_qty > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS `综合case`
FROM uat.tangshi_single_linshi_0413
WHERE rel_qty > 0  and dish_unicode IN (1009061,1009307,1020016,1009311,1009126,1009059,1009060,1009306)
and store_code = '120441'
GROUP BY adb_time
ORDER BY adb_time;






SELECT
  data_id,
  adb_time,
  data_time,
  id,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  etl_time,
  store_code,
  ds
 FROM uds.ads_itm_sell_out_increase_di
 WHERE ds = '20260423' 
AND store_name LIKE '%北京新四十三店%'
AND dish_type_name1 LIKE '%鲜切牛肉%'
;









SELECT
  id,
  shop_id,
  shop_name,
  shop_code,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  change_amount,
  old_amount,
  new_amount,
  change_type,
  change_type_name,
  change_time,
  extend_item_id,
  platform,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  dish_info,
  dish_num,
  surplus_available_stock,
  refund_lock_inventory,
  seal_order_lock_inventory,
  dish_id,
  dish_bom_detail_id,
  busi_date,
  bill_no,
  ds
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds >= '20260419' 
 AND ds <= '20260426'
 AND shop_id = '6A6E7A27CCF8A7BE000163E32A49206E'
 AND material_code = '1000538'
AND create_time >= '2026-04-21 08:00:00'
AND create_time <= '2026-04-22 08:00:00'
 ;





WITH order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,t.product_name
            ,t.total_amount
            ,t.total_amount1
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.total_amount
                        ,a.total_amount1
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num, order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num * price AS total_amount1
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = 9
                            AND     item_status <> 'cancel'
                            GROUP BY order_code
                                    ,sap_product_code
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num * price
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
            ) t
    GROUP BY t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,t.product_name
            ,t.total_amount
            ,t.total_amount1
),

material_unit AS
(
    SELECT  DISTINCT 
            material_code
            ,material_name
            ,material_base_unit_code
            ,material_base_unit_name AS base_unit_name
            ,material_unit_code
            ,unit_denominator
            ,unit_molecule
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),

store_info AS
(
    SELECT  store_code
            ,store_old_code
            ,customer_code
            ,pos_store_id
            ,store_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)

SELECT  
        t3.store_code
        ,t3.pos_store_id
        ,t3.store_name
        ,SUBSTR(t1.create_time, 1, 10) AS create_dt
        --,t1.delivery_date
        --,t1.create_time
        --,t1.unit_no
        --,t1.unit_name AS order_unit_name
        ,t2.material_base_unit_code
        ,t2.base_unit_name
        --,t1.last_modifier_time
        ,t1.sap_product_code
        ,t1.product_name
        --,t1.total_amount

        -- 转基本单位后的数量
        ,SUM(
            CAST(
                NVL(
                    t1.total_real_ship_num_sum * t2.unit_molecule / NULLIF(t2.unit_denominator, 0),
                    0
                ) AS DOUBLE
            )
        ) AS total_real_ship_num_sum

FROM    order_item t1
LEFT JOIN material_unit t2
ON      t1.sap_product_code = t2.material_code
AND     t1.unit_no = t2.material_unit_code

LEFT JOIN store_info t3
ON      t1.customer_code = t3.customer_code
WHERE sap_product_code = '1000538'
    AND t1.create_time >= '2026-04-19 00:00:00'
    AND t3.store_code IN (
    '128423',
    '128470',
    '130113',
    '130334',
    '131225',
    '133921',
    '134298',
    '134524',
    '134630',
    '134733',
    '100656'
)
 GROUP BY t3.store_code
        ,t3.pos_store_id
        ,t3.store_name
        ,SUBSTR(t1.create_time, 1, 10)
        ,t1.sap_product_code
        ,t1.product_name
        ,t2.material_base_unit_code
        ,t2.base_unit_name
ORDER BY t3.store_code
        ,create_dt   
;




SELECT
  store_code,
  store_name,
  pos_store_id,
  biz_date,
  scheme_code,
  scheme_name,
  peak_day_type,
  forecast_raw_total_kg,
  part_raw_unconstrained_kg,
  part_raw_constrained_kg,
  part_corr_constrained_kg,
  part_corr_constrained_kg_1,
  part_corr_constrained_kg_2,
  sellout_risk_score,
  sellout_factor,
  main_total_kg,
  other_total_kg,
  total_constrained_kg,
  delivery_ratio_1,
  delivery_ratio_2,
  tender_delta_kg,
  fat_delta_kg,
  dragon_delta_kg,
  total_cap_kg,
  total_corr_cap_kg,
  qty_1_kg,
  qty_2_kg,
  scheme_cap_gap_kg,
  is_main_capped,
  is_other_capped,
  material_base_unit_code,
  etl_time,
  ds
 FROM argo_2_dev.ads_beef_order_plan_di
 WHERE ds = '20260423' 
 --AND biz_date  = '20260423'
--  IN 
--  (
--     '20260420'
--  ,'20260421')
 ;



    SELECT
        dish_code,
        material_code,
        CAST(loss_rate AS DOUBLE) AS loss_rate,
        ds,
        updated_time,
        created_time,
        id,
        ROW_NUMBER() OVER (
            PARTITION BY dish_code, material_code
            ORDER BY ds DESC, updated_time DESC, created_time DESC, id DESC
        ) AS rn
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = '20260420'
      AND dr = 'N'
      AND material_code = '1000538'
      AND loss_rate IS NOT NULL;





SELECT
  pos_id,
  store_code,
  store_name,
  open_time,
  bill_time,
  clear_time,
  busi_date,
  create_time,
  modify_time,
  ts,
  bill_no,
  mbr_id,
  store_nickname,
  bill_status,
  pay_status,
  combine_status,
  daily_status,
  sales_mode,
  bill_remark,
  table_no,
  parent_id,
  table_split_no,
  account_emp_id,
  account_emp_name,
  discount_emp_id,
  discount_emp_name,
  stand_emp_id,
  stand_emp_name,
  time_region,
  time_slot,
  is_area_room,
  is_empl_dining,
  is_ustu_discount,
  is_free_charge,
  is_discount,
  is_give,
  is_aa,
  coupon_discount,
  code_discount,
  discount_rate,
  bak1,
  busi_table_cou,
  person_cou,
  small_powder_cou,
  bill_money,
  bill_origin_money,
  account_money,
  allowance_money,
  coupon_money,
  coupon_use_money,
  discount_money,
  dish_money,
  free_charge_money,
  gift_card_money,
  gift_dish_money,
  ignore_money,
  points_money,
  reduce_money,
  retreat_dish_money,
  service_money,
  goods_money,
  receivable_money,
  actual_bill_money,
  store_type,
  etl_time,
  stu_discount_name,
  stu_discount_money,
  stu_coupon_discount,
  opposite_account,
  schedule_name,
  discount_reason,
  table_money,
  taxation_money,
  is_take_out_table,
  is_parenting,
  pay_miscellaneous,
  is_ustu_vip_discount,
  student_money,
  promotion_money,
  purchase_money,
  free_benefit_money,
  main_waiter_id,
  main_waiter_name,
  tax_money,
  ds
 FROM edw_prd.dwd_trd_pos_bill_di
 WHERE ds = '20260422' 
 ;

    SELECT
        store_code,
        store_old_code,
        pos_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ;



SELECT
  data_id,
  adb_time,
  data_time,
  id,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  etl_time,
  store_code,
  ds
 FROM uds.ads_itm_sell_out_increase_di
 WHERE ds = '20260422' 
 ;


SELECT
  data_id,
  adb_time,
  data_time,
  id,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  etl_time,
  store_code,
  ds
 FROM uds.ads_itm_sell_out_increase_di
 WHERE ds = '20260422' 
 ;


SELECT
  data_id,
  adb_time,
  data_time,
  id,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  etl_time,
  store_code,
  ds
 FROM uds.ads_itm_sell_out_increase_di
 WHERE ds = '20260421' 
 AND dish_code = '90001866'
 ;


SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2.dwd_dish_status_df
 WHERE ds = '20260421' 
 AND material_code = '1000538'
 AND store_code = '100656' 
 ;





SELECT
  id,
  shop_id,
  dish_code,
  material_code,
  material_name,
  before_review_data,
  after_review_data,
  loss_rate,
  receive_loss,
  process_loss,
  production_loss,
  loss_reason,
  dr,
  created_by,
  created_time,
  updated_by,
  updated_time,
  ds
 FROM udi.ods_chain_pro_dish_loss_record_df
 WHERE ds = '20260420' 
 AND dish_code = '90001866'
 AND material_code = '1000538'
 AND dr = 'N'
 ;

SELECT
  bom_relate_id,
  material_name,
  taste_relate_id,
  bom_material_type,
  deduct_id,
  relate_id,
  bom_relate_id_b,
  materia_relate_id,
  material_code,
  material_name_b,
  standard_name,
  standard_relate_id,
  stock_usage, --单位用量
  stock_unit,
  stock_unit_code,
  dish_unicode,
  priority,
  ds
 FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
 WHERE ds = '2026042119' 
  AND material_code = '1000538'
  AND dish_unicode IN 
  (
'1003921',
'1003927',
'1003928',
'1009060',
'1015753'
  )
 ;


SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  ds,
  model
 FROM alg_prd.ads_forecast_dish_sale_evaluation_di
 WHERE ds = '20260420' 
 AND model = 'final' 
 AND dish_code = '90004669'
 ;

SELECT
  pos_store_id,
  store_code,
  material_code,
  material_name,
  material_base_unit_code,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  ds,
  type
 FROM argo_2.dwd_forecast_dish_sale_data_df
 WHERE ds = '20260421' 
 AND type = 'dish' 
 AND store_code = '100656'
 ;





SELECT
  pos_store_id,
  store_code,
  material_code,
  material_name,
  material_base_unit_code,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  ds,
  type
 FROM argo_2.dwd_forecast_dish_sale_data_df
 WHERE ds = '20260416' 
 AND material_code = '1000538'
 AND type = 'dish' 
 ;






--最新
SET odps.sql.type.system.odps2 = true;
SET odps.instance.priority = 0;

INSERT OVERWRITE TABLE argo_2_dev.dwd_forecast_dish_hourly_sample_df PARTITION (ds='${bizdate}')
WITH
-- =========================================================
-- 0. 日期特征
-- =========================================================
date_information AS (
    SELECT
        calc_date,
        MAX(is_holiday) AS is_holiday,
        MAX(is_date_attribute) AS is_date_attribute
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS calc_date,
            IF(NVL(festival_holiday, '') != '', 1, 0) AS is_holiday,
            IF(date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) t
    GROUP BY calc_date
),

-- =========================================================
-- 1. 天级基础特征
-- =========================================================
daily_feature_data AS (
    WITH base_feature_data AS (
        SELECT  a.store_code,
                a.area_city_id,
                CASE   WHEN a.area_level = '一线城市' THEN 'a'
                       WHEN a.area_level = '新一线城市' THEN 'b'
                       WHEN a.area_level = '二线城市' THEN 'c'
                       WHEN a.area_level = '三线城市' THEN 'd'
                       WHEN a.area_level = '四线城市' THEN 'e'
                       WHEN a.area_level = '五线城市' THEN 'f'
                       ELSE '0'
                END AS area_level,
                a.pro_id,
                a.mj,
                a.dish_type_children_code,
                a.day_of_week,
                a.adb_time AS ds,
                w.day_weather_code,
                w.day_air_temperature,
                w.night_weather_code,
                w.night_air_temperature,
                p.num_residence,
                p.num_school,
                p.num_shopping,
                p.num_catering,
                p.num_sights
        FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
        LEFT JOIN (
            SELECT  store_code,
                    areacode,
                    CASE   WHEN day_weather = '雾' THEN '18'
                           WHEN day_weather = '大雨' THEN '09'
                           WHEN day_weather = '中雨' THEN '08'
                           WHEN day_weather = '大暴雨' THEN '11'
                           WHEN day_weather = '阵雨' THEN '03'
                           WHEN day_weather = '多云' THEN '01'
                           WHEN day_weather = '晴' THEN '00'
                           WHEN day_weather = '小雨' THEN '07'
                           WHEN day_weather = '阴' THEN '02'
                           WHEN day_weather = '暴雨' THEN '10'
                           WHEN day_weather = '雷阵雨' THEN '04'
                           ELSE day_weather_code
                    END AS day_weather_code,
                    day_air_temperature,
                    CASE   WHEN night_weather = '雾' THEN '18'
                           WHEN night_weather = '大雨' THEN '09'
                           WHEN night_weather = '中雨' THEN '08'
                           WHEN night_weather = '大暴雨' THEN '11'
                           WHEN night_weather = '阵雨' THEN '03'
                           WHEN night_weather = '多云' THEN '01'
                           WHEN night_weather = '晴' THEN '00'
                           WHEN night_weather = '小雨' THEN '07'
                           WHEN night_weather = '阴' THEN '02'
                           WHEN night_weather = '暴雨' THEN '10'
                           WHEN night_weather = '雷阵雨' THEN '04'
                           ELSE night_weather_code
                    END AS night_weather_code,
                    night_air_temperature,
                    ds
            FROM alg_prd.ods_future_weather_week_di
            WHERE ds <= '${bizdate}'
              AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        ) w
            ON a.store_code = w.store_code
           AND a.ds = w.ds
        LEFT JOIN (
            SELECT  store_code,
                    NVL(num_residence, 0) AS num_residence,
                    IF(NVL(num_school, 0) >= 1, 1, 0) AS num_school,
                    IF(NVL(num_shopping, 0) >= 1, 1, 0) AS num_shopping,
                    CASE   WHEN NVL(num_catering, 0) > 0  AND NVL(num_catering, 0) <= 5  THEN 1
                           WHEN NVL(num_catering, 0) > 5  AND NVL(num_catering, 0) <= 10 THEN 2
                           WHEN NVL(num_catering, 0) > 10 AND NVL(num_catering, 0) <= 15 THEN 3
                           WHEN NVL(num_catering, 0) > 15 AND NVL(num_catering, 0) <= 20 THEN 4
                           WHEN NVL(num_catering, 0) > 20 AND NVL(num_catering, 0) <= 25 THEN 5
                           WHEN NVL(num_catering, 0) > 25 AND NVL(num_catering, 0) <= 30 THEN 6
                           WHEN NVL(num_catering, 0) > 30 AND NVL(num_catering, 0) <= 35 THEN 7
                           WHEN NVL(num_catering, 0) > 35 AND NVL(num_catering, 0) <= 40 THEN 8
                           WHEN NVL(num_catering, 0) > 40 AND NVL(num_catering, 0) <= 45 THEN 9
                           ELSE 0
                    END AS num_catering,
                    CASE   WHEN NVL(num_sights, 0) = 0 THEN 0
                           WHEN NVL(num_sights, 0) = 1 THEN 1
                           WHEN NVL(num_sights, 0) = 2 THEN 2
                           WHEN NVL(num_sights, 0) = 3 THEN 3
                           WHEN NVL(num_sights, 0) = 4 THEN 4
                           WHEN NVL(num_sights, 0) >= 5 THEN 5
                           ELSE 0
                    END AS num_sights
            FROM alg_prd.ods_store_poi_features_df
            WHERE ds = '20240710'
        ) p
            ON a.store_code = p.store_code
        WHERE a.ds <= '${bizdate}'
          AND a.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ),

    dish_mapping_data AS (
        SELECT DISTINCT
               dish_unicode,
               dish_type_children_code,
               store_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds = MAX_PT('cmdm.dim_itm_dish')
    ),

    online_model_forecast AS (
        SELECT  store_code,
                dish_unicode,
                forecast_date,
                forecast_qty
        FROM (
            SELECT  store_code,
                    dish_unicode,
                    forecast_date,
                    forecast_qty,
                    ROW_NUMBER() OVER (
                        PARTITION BY store_code, dish_unicode, forecast_date
                        ORDER BY ds DESC
                    ) AS rn
            FROM alg_prd.dws_forecast_dish_sale_result_di
            WHERE ds > 20240401
              AND forecast_date = TO_CHAR(
                    DATE_SUB(TO_DATE(ds, 'yyyymmdd'), -1),
                    'yyyymmdd'
              )
        ) t
        WHERE rn = 1
    )

    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            b.dish_unicode,
            c.forecast_qty AS baseline_forecast_qty,
            NVL(d.is_holiday, 0) AS is_holiday,
            NVL(d.is_date_attribute, 0) AS is_date_attribute,
            CASE
                WHEN NVL(d.is_holiday, 0) = 1 OR NVL(d.is_date_attribute, 0) = 1 THEN 1
                ELSE 0
            END AS is_big_day
    FROM base_feature_data a
    INNER JOIN dish_mapping_data b
        ON a.dish_type_children_code = b.dish_type_children_code
       AND a.store_code = b.store_code
    LEFT JOIN online_model_forecast c
        ON b.store_code = c.store_code
       AND b.dish_unicode = c.dish_unicode
       AND a.ds = c.forecast_date
    LEFT JOIN date_information d
        ON a.ds = d.calc_date
),

-- =========================================================
-- 2. 菜品映射：用于从下单明细映射到 dish_unicode
-- =========================================================
dish_dim_mapping AS (
    SELECT DISTINCT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds <= '${bizdate}'
      AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
),

-- =========================================================
-- 3. 小时销量 label
-- =========================================================
hourly_order_label AS (
    SELECT  o.store_code,
            d.dish_unicode,
            REPLACE(o.busi_date, '-', '') AS ds,
            HOUR(
                CAST(
                    FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                    AS TIMESTAMP
                )
            ) AS sale_hour,
            SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS hour_sale_quantity
    FROM edw_prd.dwd_trd_order_di o
    INNER JOIN dish_dim_mapping d
        ON o.store_code = d.store_code
       AND o.dish_connect_stan_id = d.mdm_dish_id
       AND REPLACE(o.busi_date, '-', '') = d.ds
    WHERE o.ds <= '${bizdate}'
      AND o.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
      AND o.is_combo_detail = 'N'
      AND NVL(o.quantity, 0) > 0
      AND o.dish_connect_stan_id IS NOT NULL
      AND o.order_dish_time IS NOT NULL
    GROUP BY o.store_code,
             d.dish_unicode,
             REPLACE(o.busi_date, '-', ''),
             HOUR(
                 CAST(
                     FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                     AS TIMESTAMP
                 )
             )
),

dish_day_sale AS (
    SELECT  store_code,
            ds,
            dish_unicode,
            SUM(hour_sale_quantity) AS day_total_quantity
    FROM hourly_order_label
    GROUP BY store_code,
             ds,
             dish_unicode
),

top50_dish_per_day AS (
    SELECT  store_code,
            ds,
            dish_unicode
    FROM (
        SELECT  store_code,
                ds,
                dish_unicode,
                ROW_NUMBER() OVER (
                    PARTITION BY store_code, ds
                    ORDER BY day_total_quantity DESC, dish_unicode
                ) AS top50_rank
        FROM dish_day_sale
    ) t
    WHERE top50_rank <= 50
),

filtered_daily_feature_data AS (
    SELECT  a.*
    FROM daily_feature_data a
    INNER JOIN top50_dish_per_day b
        ON a.store_code = b.store_code
       AND a.ds = b.ds
       AND a.dish_unicode = b.dish_unicode
),

-- =========================================================
-- 4. 扩成 24 小时
-- =========================================================
daily_feature_expand_hour AS (
    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            a.dish_unicode,
            a.baseline_forecast_qty,
            a.is_holiday,
            a.is_date_attribute,
            a.is_big_day,
            hh.sale_hour
    FROM filtered_daily_feature_data a
    LATERAL VIEW POSEXPLODE(SPLIT(REPEAT('x,', 23) || 'x', ',')) hh AS sale_hour, dummy_col
),

sample_joined AS (
    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.sale_hour,
            CASE
                WHEN a.sale_hour BETWEEN 0 AND 5 THEN '00_05'
                WHEN a.sale_hour BETWEEN 6 AND 9 THEN '06_09'
                WHEN a.sale_hour BETWEEN 10 AND 11 THEN '10_11'
                WHEN a.sale_hour BETWEEN 12 AND 13 THEN '12_13'
                WHEN a.sale_hour BETWEEN 14 AND 16 THEN '14_16'
                WHEN a.sale_hour BETWEEN 17 AND 18 THEN '17_18'
                WHEN a.sale_hour BETWEEN 19 AND 20 THEN '19_20'
                ELSE '21_23'
            END AS hour_bucket,
            CASE
                WHEN a.sale_hour BETWEEN 10 AND 14 THEN 'lunch'
                WHEN a.sale_hour BETWEEN 17 AND 21 THEN 'dinner'
                WHEN a.sale_hour BETWEEN 6 AND 9 THEN 'breakfast'
                ELSE 'other'
            END AS meal_period,
            CASE
                WHEN a.day_of_week IN ('6', '7', '周六', '周日') THEN 1
                ELSE 0
            END AS is_weekend,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            a.dish_unicode,
            a.baseline_forecast_qty,
            a.is_holiday,
            a.is_date_attribute,
            a.is_big_day,
            NVL(b.hour_sale_quantity, 0) AS hour_sale_quantity
    FROM daily_feature_expand_hour a
    LEFT JOIN hourly_order_label b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.ds
       AND a.sale_hour = b.sale_hour
),

sample_with_day_total AS (
    SELECT  *,
            SUM(hour_sale_quantity) OVER (
                PARTITION BY store_code, dish_unicode, ds
            ) AS day_total_quantity
    FROM sample_joined
),

sample_with_ratio AS (
    SELECT  *,
            CASE
                WHEN day_total_quantity > 0 THEN hour_sale_quantity / day_total_quantity
                ELSE 0
            END AS hour_sale_ratio
    FROM sample_with_day_total
),

-- =========================================================
-- 5. 严格按自然日回看 lag
-- =========================================================
sample_with_naturalday_lag AS (
    SELECT  a.*,

            b1.hour_sale_quantity AS lag_1d_same_hour_qty,
            b7.hour_sale_quantity AS lag_7d_same_hour_qty,

            b1.hour_sale_ratio    AS lag_1d_same_hour_ratio,
            b7.hour_sale_ratio    AS lag_7d_same_hour_ratio,

            avg7.hist_7d_hour_avg_qty,
            avg7.hist_7d_hour_avg_ratio

    FROM sample_with_ratio a

    LEFT JOIN sample_with_ratio b1
        ON a.store_code = b1.store_code
       AND a.dish_unicode = b1.dish_unicode
       AND a.sale_hour = b1.sale_hour
       AND b1.ds = TO_CHAR(
            DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd'),
            'yyyymmdd'
       )

    LEFT JOIN sample_with_ratio b7
        ON a.store_code = b7.store_code
       AND a.dish_unicode = b7.dish_unicode
       AND a.sale_hour = b7.sale_hour
       AND b7.ds = TO_CHAR(
            DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -7, 'dd'),
            'yyyymmdd'
       )

    LEFT JOIN (
        SELECT  cur.store_code,
                cur.dish_unicode,
                cur.sale_hour,
                cur.ds,
                AVG(hist.hour_sale_quantity) AS hist_7d_hour_avg_qty,
                AVG(hist.hour_sale_ratio)    AS hist_7d_hour_avg_ratio
        FROM sample_with_ratio cur
        LEFT JOIN sample_with_ratio hist
            ON cur.store_code = hist.store_code
           AND cur.dish_unicode = hist.dish_unicode
           AND cur.sale_hour = hist.sale_hour
           AND TO_DATE(hist.ds, 'yyyymmdd') >= DATEADD(TO_DATE(cur.ds, 'yyyymmdd'), -7, 'dd')
           AND TO_DATE(hist.ds, 'yyyymmdd') <  TO_DATE(cur.ds, 'yyyymmdd')
        GROUP BY cur.store_code,
                 cur.dish_unicode,
                 cur.sale_hour,
                 cur.ds
    ) avg7
        ON a.store_code = avg7.store_code
       AND a.dish_unicode = avg7.dish_unicode
       AND a.sale_hour = avg7.sale_hour
       AND a.ds = avg7.ds
),

-- =========================================================
-- 6. 节假日 x 小时分布先验特征
-- =========================================================
holiday_hour_prior AS (
    SELECT  cur.store_code,
            cur.dish_unicode,
            cur.sale_hour,
            cur.ds,
            AVG(hist.hour_sale_ratio)    AS hist_holiday_hour_avg_ratio,
            AVG(hist.hour_sale_quantity) AS hist_holiday_hour_avg_qty
    FROM sample_with_ratio cur
    LEFT JOIN sample_with_ratio hist
        ON cur.store_code = hist.store_code
       AND cur.dish_unicode = hist.dish_unicode
       AND cur.sale_hour = hist.sale_hour
       AND cur.is_holiday = hist.is_holiday
       AND cur.is_date_attribute = hist.is_date_attribute
       AND cur.is_big_day = hist.is_big_day
       AND TO_DATE(hist.ds, 'yyyymmdd') >= DATEADD(TO_DATE(cur.ds, 'yyyymmdd'), -30, 'dd')
       AND TO_DATE(hist.ds, 'yyyymmdd') <  TO_DATE(cur.ds, 'yyyymmdd')
    GROUP BY cur.store_code,
             cur.dish_unicode,
             cur.sale_hour,
             cur.ds
),

final_data AS (
    SELECT  a.*,
            b.hist_holiday_hour_avg_ratio,
            b.hist_holiday_hour_avg_qty
    FROM sample_with_naturalday_lag a
    LEFT JOIN holiday_hour_prior b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.sale_hour = b.sale_hour
       AND a.ds = b.ds
)

SELECT  store_code,
        area_city_id,
        area_level,
        pro_id,
        mj,
        dish_type_children_code,
        day_of_week,
        sale_hour,
        hour_bucket,
        meal_period,
        is_weekend,
        day_weather_code,
        day_air_temperature,
        night_weather_code,
        night_air_temperature,
        CAST(num_residence AS BIGINT) AS num_residence,
        CAST(num_school AS BIGINT) AS num_school,
        CAST(num_shopping AS BIGINT) AS num_shopping,
        CAST(num_catering AS BIGINT) AS num_catering,
        CAST(num_sights AS BIGINT) AS num_sights,
        dish_unicode,
        baseline_forecast_qty,
        is_holiday,
        is_date_attribute,
        is_big_day,
        hour_sale_quantity,
        day_total_quantity,
        hour_sale_ratio,
        lag_1d_same_hour_qty,
        lag_7d_same_hour_qty,
        lag_1d_same_hour_ratio,
        lag_7d_same_hour_ratio,
        hist_7d_hour_avg_qty,
        hist_7d_hour_avg_ratio,
        hist_holiday_hour_avg_ratio,
        hist_holiday_hour_avg_qty,
        ds AS sample_date
FROM final_data
;



SELECT
    COUNT(*) AS total_cnt,
    SUM(CASE WHEN o.order_time_ex IS NULL THEN 1 ELSE 0 END) AS null_cnt
FROM edw_prd.dwd_trd_order_di o
WHERE o.ds <= '${bizdate}'
  AND o.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
  AND o.is_combo_detail = 'N'
  AND NVL(o.quantity, 0) > 0
  AND o.dish_connect_stan_id IS NOT NULL
;



WITH dish_dim_mapping AS (
    SELECT DISTINCT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds <= '${bizdate}'
      AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
)
    SELECT  o.store_code,
            d.dish_unicode,
            REPLACE(o.busi_date, '-', '') AS ds,
            HOUR(
                CAST(
                    FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                    AS TIMESTAMP
                )
            ) AS sale_hour,
            SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS hour_sale_quantity
    FROM edw_prd.dwd_trd_order_di o
    INNER JOIN dish_dim_mapping d
        ON o.store_code = d.store_code
       AND o.dish_connect_stan_id = d.mdm_dish_id
       AND REPLACE(o.busi_date, '-', '') = d.ds
    WHERE o.ds <= '${bizdate}'
      AND o.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
      AND o.is_combo_detail = 'N'
      AND NVL(o.quantity, 0) > 0
      AND o.dish_connect_stan_id IS NOT NULL
    GROUP BY o.store_code,
             d.dish_unicode,
             REPLACE(o.busi_date, '-', ''),
             HOUR(
                 CAST(
                     FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                     AS TIMESTAMP
                 )
             )
;








SET odps.sql.type.system.odps2 = true;
SET odps.instance.priority = 0;

--INSERT OVERWRITE TABLE argo_2_dev.dwd_forecast_dish_hourly_sample_df PARTITION (ds='${bizdate}')
WITH
-- =========================================================
-- 0. 日期特征
-- =========================================================
date_information AS (
    SELECT
        calc_date,
        MAX(is_holiday) AS is_holiday,
        MAX(is_date_attribute) AS is_date_attribute
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS calc_date,
            IF(NVL(festival_holiday, '') != '', 1, 0) AS is_holiday,
            IF(date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) t
    GROUP BY calc_date
),

-- =========================================================
-- 1. 天级基础特征
-- =========================================================
daily_feature_data AS (
    WITH base_feature_data AS (
        SELECT  a.store_code,
                a.area_city_id,
                CASE   WHEN a.area_level = '一线城市' THEN 'a'
                       WHEN a.area_level = '新一线城市' THEN 'b'
                       WHEN a.area_level = '二线城市' THEN 'c'
                       WHEN a.area_level = '三线城市' THEN 'd'
                       WHEN a.area_level = '四线城市' THEN 'e'
                       WHEN a.area_level = '五线城市' THEN 'f'
                       ELSE '0'
                END AS area_level,
                a.pro_id,
                a.mj,
                a.dish_type_children_code,
                a.day_of_week,
                a.adb_time AS ds,
                w.day_weather_code,
                w.day_air_temperature,
                w.night_weather_code,
                w.night_air_temperature,
                p.num_residence,
                p.num_school,
                p.num_shopping,
                p.num_catering,
                p.num_sights
        FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
        LEFT JOIN (
            SELECT  store_code,
                    areacode,
                    CASE   WHEN day_weather = '雾' THEN '18'
                           WHEN day_weather = '大雨' THEN '09'
                           WHEN day_weather = '中雨' THEN '08'
                           WHEN day_weather = '大暴雨' THEN '11'
                           WHEN day_weather = '阵雨' THEN '03'
                           WHEN day_weather = '多云' THEN '01'
                           WHEN day_weather = '晴' THEN '00'
                           WHEN day_weather = '小雨' THEN '07'
                           WHEN day_weather = '阴' THEN '02'
                           WHEN day_weather = '暴雨' THEN '10'
                           WHEN day_weather = '雷阵雨' THEN '04'
                           ELSE day_weather_code
                    END AS day_weather_code,
                    day_air_temperature,
                    CASE   WHEN night_weather = '雾' THEN '18'
                           WHEN night_weather = '大雨' THEN '09'
                           WHEN night_weather = '中雨' THEN '08'
                           WHEN night_weather = '大暴雨' THEN '11'
                           WHEN night_weather = '阵雨' THEN '03'
                           WHEN night_weather = '多云' THEN '01'
                           WHEN night_weather = '晴' THEN '00'
                           WHEN night_weather = '小雨' THEN '07'
                           WHEN night_weather = '阴' THEN '02'
                           WHEN night_weather = '暴雨' THEN '10'
                           WHEN night_weather = '雷阵雨' THEN '04'
                           ELSE night_weather_code
                    END AS night_weather_code,
                    night_air_temperature,
                    ds
            FROM alg_prd.ods_future_weather_week_di
            WHERE ds <= '${bizdate}'
              AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        ) w
            ON a.store_code = w.store_code
           AND a.ds = w.ds
        LEFT JOIN (
            SELECT  store_code,
                    NVL(num_residence, 0) AS num_residence,
                    IF(NVL(num_school, 0) >= 1, 1, 0) AS num_school,
                    IF(NVL(num_shopping, 0) >= 1, 1, 0) AS num_shopping,
                    CASE   WHEN NVL(num_catering, 0) > 0  AND NVL(num_catering, 0) <= 5  THEN 1
                           WHEN NVL(num_catering, 0) > 5  AND NVL(num_catering, 0) <= 10 THEN 2
                           WHEN NVL(num_catering, 0) > 10 AND NVL(num_catering, 0) <= 15 THEN 3
                           WHEN NVL(num_catering, 0) > 15 AND NVL(num_catering, 0) <= 20 THEN 4
                           WHEN NVL(num_catering, 0) > 20 AND NVL(num_catering, 0) <= 25 THEN 5
                           WHEN NVL(num_catering, 0) > 25 AND NVL(num_catering, 0) <= 30 THEN 6
                           WHEN NVL(num_catering, 0) > 30 AND NVL(num_catering, 0) <= 35 THEN 7
                           WHEN NVL(num_catering, 0) > 35 AND NVL(num_catering, 0) <= 40 THEN 8
                           WHEN NVL(num_catering, 0) > 40 AND NVL(num_catering, 0) <= 45 THEN 9
                           ELSE 0
                    END AS num_catering,
                    CASE   WHEN NVL(num_sights, 0) = 0 THEN 0
                           WHEN NVL(num_sights, 0) = 1 THEN 1
                           WHEN NVL(num_sights, 0) = 2 THEN 2
                           WHEN NVL(num_sights, 0) = 3 THEN 3
                           WHEN NVL(num_sights, 0) = 4 THEN 4
                           WHEN NVL(num_sights, 0) >= 5 THEN 5
                           ELSE 0
                    END AS num_sights
            FROM alg_prd.ods_store_poi_features_df
            WHERE ds = '20240710'
        ) p
            ON a.store_code = p.store_code
        WHERE a.ds <= '${bizdate}'
          AND a.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ),

    dish_mapping_data AS (
        SELECT DISTINCT
               dish_unicode,
               dish_type_children_code,
               store_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds = MAX_PT('cmdm.dim_itm_dish')
    ),
    online_model_forecast AS (
    SELECT  store_code,
            dish_unicode,
            forecast_date,
            forecast_qty
    FROM (
        SELECT  store_code,
                dish_unicode,
                forecast_date,
                forecast_qty,
                ROW_NUMBER() OVER (
                    PARTITION BY store_code, dish_unicode, forecast_date
                    ORDER BY ds DESC
                ) AS rn
        FROM alg_prd.dws_forecast_dish_sale_result_di
        WHERE ds > 20240401
          AND forecast_date = TO_CHAR(
                DATE_SUB(TO_DATE(ds, 'yyyymmdd'), -1),
                'yyyymmdd'
          )
    ) t
    WHERE rn = 1
)


    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            b.dish_unicode,
            c.forecast_qty AS baseline_forecast_qty,
            NVL(d.is_holiday, 0) AS is_holiday,
            NVL(d.is_date_attribute, 0) AS is_date_attribute,
            CASE
                WHEN NVL(d.is_holiday, 0) = 1 OR NVL(d.is_date_attribute, 0) = 1 THEN 1
                ELSE 0
            END AS is_big_day
    FROM base_feature_data a
    INNER JOIN dish_mapping_data b
        ON a.dish_type_children_code = b.dish_type_children_code
       AND a.store_code = b.store_code
    LEFT JOIN online_model_forecast c
        ON b.store_code = c.store_code
       AND b.dish_unicode = c.dish_unicode
       AND a.ds = c.forecast_date
    LEFT JOIN date_information d
        ON a.ds = d.calc_date
),

-- =========================================================
-- 2. 菜品映射：用于从下单明细映射到 dish_unicode
-- =========================================================
dish_dim_mapping AS (
    SELECT DISTINCT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds <= '${bizdate}'
      AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
),

-- =========================================================
-- 3. 小时销量 label
-- =========================================================
hourly_order_label AS (
    -- order_time_ex is empty in the current source data. Use order_dish_time
    -- (Unix epoch in milliseconds) to derive the sale hour instead.
    SELECT  o.store_code,
            d.dish_unicode,
            REPLACE(o.busi_date, '-', '') AS ds,
            HOUR(
                CAST(
                    FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                    AS TIMESTAMP
                )
            ) AS sale_hour,
            SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS hour_sale_quantity
    FROM edw_prd.dwd_trd_order_di o
    INNER JOIN dish_dim_mapping d
        ON o.store_code = d.store_code
       AND o.dish_connect_stan_id = d.mdm_dish_id
       AND REPLACE(o.busi_date, '-', '') = d.ds
    WHERE o.ds <= '${bizdate}'
      AND o.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
      AND o.is_combo_detail = 'N'
      AND NVL(o.quantity, 0) > 0
      AND o.dish_connect_stan_id IS NOT NULL
    GROUP BY o.store_code,
             d.dish_unicode,
             REPLACE(o.busi_date, '-', ''),
             HOUR(
                 CAST(
                     FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT))
                     AS TIMESTAMP
                 )
             )
),

-- =========================================================
-- 4. 扩成 24 小时
-- =========================================================
daily_feature_expand_hour AS (
    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            a.dish_unicode,
            a.baseline_forecast_qty,
            a.is_holiday,
            a.is_date_attribute,
            a.is_big_day,
            hh.sale_hour
    FROM daily_feature_data a
    LATERAL VIEW POSEXPLODE(SPLIT(REPEAT('x,', 23) || 'x', ',')) hh AS sale_hour, dummy_col
),

sample_joined AS (
    SELECT  a.store_code,
            a.area_city_id,
            a.area_level,
            a.pro_id,
            a.mj,
            a.dish_type_children_code,
            a.day_of_week,
            a.ds,
            a.sale_hour,
            CASE
                WHEN a.sale_hour BETWEEN 0 AND 5 THEN '00_05'
                WHEN a.sale_hour BETWEEN 6 AND 9 THEN '06_09'
                WHEN a.sale_hour BETWEEN 10 AND 11 THEN '10_11'
                WHEN a.sale_hour BETWEEN 12 AND 13 THEN '12_13'
                WHEN a.sale_hour BETWEEN 14 AND 16 THEN '14_16'
                WHEN a.sale_hour BETWEEN 17 AND 18 THEN '17_18'
                WHEN a.sale_hour BETWEEN 19 AND 20 THEN '19_20'
                ELSE '21_23'
            END AS hour_bucket,
            CASE
                WHEN a.sale_hour BETWEEN 10 AND 14 THEN 'lunch'
                WHEN a.sale_hour BETWEEN 17 AND 21 THEN 'dinner'
                WHEN a.sale_hour BETWEEN 6 AND 9 THEN 'breakfast'
                ELSE 'other'
            END AS meal_period,
            CASE
                WHEN a.day_of_week IN ('6', '7', '周六', '周日') THEN 1
                ELSE 0
            END AS is_weekend,
            a.day_weather_code,
            a.day_air_temperature,
            a.night_weather_code,
            a.night_air_temperature,
            a.num_residence,
            a.num_school,
            a.num_shopping,
            a.num_catering,
            a.num_sights,
            a.dish_unicode,
            a.baseline_forecast_qty,
            a.is_holiday,
            a.is_date_attribute,
            a.is_big_day,
            NVL(b.hour_sale_quantity, 0) AS hour_sale_quantity
    FROM daily_feature_expand_hour a
    LEFT JOIN hourly_order_label b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.ds
       AND a.sale_hour = b.sale_hour
),

sample_with_day_total AS (
    SELECT  *,
            SUM(hour_sale_quantity) OVER (
                PARTITION BY store_code, dish_unicode, ds
            ) AS day_total_quantity
    FROM sample_joined
),

sample_with_ratio AS (
    SELECT  *,
            CASE
                WHEN day_total_quantity > 0 THEN hour_sale_quantity / day_total_quantity
                ELSE 0
            END AS hour_sale_ratio
    FROM sample_with_day_total
),

-- =========================================================
-- 5. 严格按自然日回看 lag
-- =========================================================
sample_with_naturalday_lag AS (
    SELECT  a.*,

            b1.hour_sale_quantity AS lag_1d_same_hour_qty,
            b7.hour_sale_quantity AS lag_7d_same_hour_qty,

            b1.hour_sale_ratio    AS lag_1d_same_hour_ratio,
            b7.hour_sale_ratio    AS lag_7d_same_hour_ratio,

            avg7.hist_7d_hour_avg_qty,
            avg7.hist_7d_hour_avg_ratio

    FROM sample_with_ratio a

    LEFT JOIN sample_with_ratio b1
        ON a.store_code = b1.store_code
       AND a.dish_unicode = b1.dish_unicode
       AND a.sale_hour = b1.sale_hour
       AND b1.ds = TO_CHAR(
            DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd'),
            'yyyymmdd'
       )

    LEFT JOIN sample_with_ratio b7
        ON a.store_code = b7.store_code
       AND a.dish_unicode = b7.dish_unicode
       AND a.sale_hour = b7.sale_hour
       AND b7.ds = TO_CHAR(
            DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -7, 'dd'),
            'yyyymmdd'
       )

    LEFT JOIN (
        SELECT  cur.store_code,
                cur.dish_unicode,
                cur.sale_hour,
                cur.ds,
                AVG(hist.hour_sale_quantity) AS hist_7d_hour_avg_qty,
                AVG(hist.hour_sale_ratio)    AS hist_7d_hour_avg_ratio
        FROM sample_with_ratio cur
        LEFT JOIN sample_with_ratio hist
            ON cur.store_code = hist.store_code
           AND cur.dish_unicode = hist.dish_unicode
           AND cur.sale_hour = hist.sale_hour
           AND TO_DATE(hist.ds, 'yyyymmdd') >= DATEADD(TO_DATE(cur.ds, 'yyyymmdd'), -7, 'dd')
           AND TO_DATE(hist.ds, 'yyyymmdd') <  TO_DATE(cur.ds, 'yyyymmdd')
        GROUP BY cur.store_code,
                 cur.dish_unicode,
                 cur.sale_hour,
                 cur.ds
    ) avg7
        ON a.store_code = avg7.store_code
       AND a.dish_unicode = avg7.dish_unicode
       AND a.sale_hour = avg7.sale_hour
       AND a.ds = avg7.ds
),

-- =========================================================
-- 6. 节假日 x 小时分布先验特征
--    同门店+同菜品+同小时+同节假日属性组合的历史均值
-- =========================================================
holiday_hour_prior AS (
    SELECT  cur.store_code,
            cur.dish_unicode,
            cur.sale_hour,
            cur.ds,
            AVG(hist.hour_sale_ratio)    AS hist_holiday_hour_avg_ratio,
            AVG(hist.hour_sale_quantity) AS hist_holiday_hour_avg_qty
    FROM sample_with_ratio cur
    LEFT JOIN sample_with_ratio hist
        ON cur.store_code = hist.store_code
       AND cur.dish_unicode = hist.dish_unicode
       AND cur.sale_hour = hist.sale_hour
       AND cur.is_holiday = hist.is_holiday
       AND cur.is_date_attribute = hist.is_date_attribute
       AND cur.is_big_day = hist.is_big_day
       AND TO_DATE(hist.ds, 'yyyymmdd') >= DATEADD(TO_DATE(cur.ds, 'yyyymmdd'), -30, 'dd')
       AND TO_DATE(hist.ds, 'yyyymmdd') <  TO_DATE(cur.ds, 'yyyymmdd')
    GROUP BY cur.store_code,
             cur.dish_unicode,
             cur.sale_hour,
             cur.ds
),

final_data AS (
    SELECT  a.*,
            b.hist_holiday_hour_avg_ratio,
            b.hist_holiday_hour_avg_qty
    FROM sample_with_naturalday_lag a
    LEFT JOIN holiday_hour_prior b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.sale_hour = b.sale_hour
       AND a.ds = b.ds
)

SELECT  store_code,
        area_city_id,
        area_level,
        pro_id,
        mj,
        dish_type_children_code,
        day_of_week,
        sale_hour,
        hour_bucket,
        meal_period,
        is_weekend,
        day_weather_code,
        day_air_temperature,
        night_weather_code,
        night_air_temperature,
        CAST(num_residence AS BIGINT) AS num_residence,
        CAST(num_school AS BIGINT) AS num_school,
        CAST(num_shopping AS BIGINT) AS num_shopping,
        CAST(num_catering AS BIGINT) AS num_catering,
        CAST(num_sights AS BIGINT) AS num_sights,
        dish_unicode,
        baseline_forecast_qty,
        is_holiday,
        is_date_attribute,
        is_big_day,
        hour_sale_quantity,
        day_total_quantity,
        hour_sale_ratio,
        lag_1d_same_hour_qty,
        lag_7d_same_hour_qty,
        lag_1d_same_hour_ratio,
        lag_7d_same_hour_ratio,
        hist_7d_hour_avg_qty,
        hist_7d_hour_avg_ratio,
        hist_holiday_hour_avg_ratio,
        hist_holiday_hour_avg_qty,
        ds AS sample_date
FROM final_data
WHERE store_code = '123566'
;




SELECT
    store_code,
    dish_unicode,
    sale_hour,
    sample_date,
    COUNT(*) AS cnt
FROM argo_2_dev.dwd_forecast_dish_hourly_sample_df
WHERE ds = '20260414'   -- 如果只看某一天，建议加上
GROUP BY
    store_code,
    dish_unicode,
    sale_hour,
    sample_date
ORDER BY cnt DESC
;










SELECT
  id,
  dish_connect_stan_id,
  store_code,
  store_name,
  dish_code,
  dish_name,
  standard_id,
  standard_name,
  dish_type,
  dish_price,
  busi_date,
  sale_quantity,
  sale_money,
  retreat_quantity,
  retreat_money,
  gift_quantity,
  gift_money,
  coupon_quantity,
  coupon_money,
  free_quantity,
  free_money,
  pay_quantity,
  pay_money,
  avg_bill_discount_money,
  ignore_money,
  gift_card_money,
  dish_discount_money,
  dish_discount_money_ft,
  income_exp_promotion,
  income_exp_promotion_ft,
  income_exp_promotion_tax,
  income_exp_promotion_net,
  store_type,
  etl_time,
  pt_time,
  order_quantity,
  dish_full_name,
  free_benefit_quantity,
  free_benefit_money,
  change_pot_quantity,
  ds
 FROM edw_prd.dws_trd_dish_sale_shop_di
 WHERE ds = '20260413' 
    AND store_code = '102032'
 ;

SELECT
  order_dish_id,
  bill_no,
  pos_id,
  dish_name,
  dish_unit,
  dish_status,
  dish_abnormal_status,
  order_time_ex,
  oper_type,
  operator,
  dish_type,
  parent_id,
  is_combo_detail,
  practice,
  open_time_ex,
  schedule_id,
  schedule_name,
  actual_price,
  service_charge_money,
  dish_discount_money,
  avg_bill_discount_money,
  ignore_money,
  quantity,
  dish_price,
  member_price,
  cost_price,
  dish_id,
  table_id,
  is_diy,
  is_free,
  order_dish_time_ex,
  order_time,
  open_time,
  order_dish_time,
  shop_country,
  busi_date,
  store_code,
  store_name,
  dish_connect_stan_id,
  pos_store_id,
  mbr_id,
  waiter_id,
  gift_card_money,
  give_employee_name,
  give_employee_no,
  etl_time,
  dish_full_name,
  dish_code,
  change_pot_reason,
  change_pot_detail_id,
  tax_type,
  tax_type_code,
  tax_rate,
  tax_money,
  ds
 FROM edw_prd.dwd_trd_order_di
 WHERE ds = '20260413' 
    --AND dish_connect_stan_id = '6CD4AAD91EC0FC98000163E10FA4A000-6CD4AAD919C0FC98000163E10FA4A000-C13352877C000000A60000000016E000'

 ;











--物料状态case
--
WITH bom_rel AS (
    SELECT
        r.pos_store_id,
        r.store_code,
        r.bom_relate_id,
        r.dish_code,
        m.material_code,
        m.material_name,
        m.materia_relate_id
    FROM argo_2.dwd_bom_relate_view_df r
    JOIN udi.src_aidish_pro_bom_stock_consume_df m
      ON r.bom_relate_id = m.bom_relate_id
    WHERE r.ds = '2026041011'
      AND m.ds = '20260409'
      --AND m.status = 'Y'
      --AND m.dr = 'N'
      AND r.pos_store_id = 'C13352877C000000A60000000016E000'
      AND m.material_code IN ('4041180','4726796','4052317')
),
dish_valid_dim AS (
    SELECT
        pos_store_id,
        store_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        'dim_itm_dish' AS src
    FROM cmdm.dim_itm_dish
    WHERE ds = '20260409'
      --AND is_sale = 'Y'
     -- AND is_delete = 'N'
    GROUP BY pos_store_id,store_code,dish_code
),
dish_valid_yc AS (
    SELECT
        shop_id AS pos_store_id,
        shop_code AS store_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        'ads_yc_store_dish_df' AS src
    FROM argo_2.ads_yc_store_dish_df
    WHERE ds = '20260410'
      --AND eff_status = 1
      --AND state = 1
    GROUP BY shop_id,shop_code,dish_code
),
dish_valid_all AS (
    SELECT * FROM dish_valid_dim
    UNION ALL
    SELECT * FROM dish_valid_yc
),
dish_any_dim AS (
    SELECT
        pos_store_id,
        store_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        MAX(is_sale) AS is_sale,
        MAX(is_delete) AS is_delete
    FROM cmdm.dim_itm_dish
    WHERE ds = '20260409'
    GROUP BY pos_store_id,store_code,dish_code
),
dish_any_yc AS (
    SELECT
        shop_id AS pos_store_id,
        shop_code AS store_code,
        dish_code,
        MAX(dish_name) AS dish_name,
        MAX(CAST(eff_status AS STRING)) AS eff_status,
        MAX(CAST(state AS STRING)) AS state
    FROM argo_2.ads_yc_store_dish_df
    WHERE ds = '20260410'
    GROUP BY shop_id,shop_code,dish_code
)
SELECT
    b.pos_store_id AS shop_id,
    b.store_code,
    b.material_code,
    b.material_name,
    b.materia_relate_id,
    b.bom_relate_id,
    b.dish_code,

    va.dish_name AS valid_dish_name,
    va.src AS valid_dish_src,

    da.dish_name AS dim_dish_name,
    da.is_sale AS dim_is_sale,
    da.is_delete AS dim_is_delete,

    ya.dish_name AS yc_dish_name,
    ya.eff_status AS yc_eff_status,
    ya.state AS yc_state,

    CASE
        WHEN b.dish_code IS NULL THEN '无BOM关系'
        WHEN va.dish_code IS NOT NULL THEN '有BOM关系，且菜品在有效菜品池'
        WHEN da.dish_code IS NOT NULL AND (da.is_sale <> 'Y' OR da.is_delete <> 'N')
            THEN '有BOM关系，但dim菜品非有效状态'
        WHEN ya.dish_code IS NOT NULL AND (ya.eff_status <> '1' OR ya.state <> '1')
            THEN '有BOM关系，但云菜单菜品非有效状态'
        WHEN da.dish_code IS NULL AND ya.dish_code IS NULL
            THEN '有BOM关系，但菜品主数据里查不到'
        ELSE '有BOM关系，但未进入有效菜品池'
    END AS reason_judge
FROM bom_rel b
LEFT JOIN dish_valid_all va
  ON b.pos_store_id = va.pos_store_id
 AND b.dish_code = va.dish_code
LEFT JOIN dish_any_dim da
  ON b.pos_store_id = da.pos_store_id
 AND b.dish_code = da.dish_code
LEFT JOIN dish_any_yc ya
  ON b.pos_store_id = ya.pos_store_id
 AND b.dish_code = ya.dish_code
ORDER BY b.material_code, b.dish_code;


--

SELECT
  mdm_dish_id,
  pos_store_id,
  store_code,
  store_name,
  dish_id,
  dish_code,
  dish_name,
  standard_id,
  standard_code,
  standard_name,
  unit_name,
  dish_show_name,
  dish_type,
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name,
  dish_short_code,
  quick_code,
  dish_unicode,
  introduction,
  dish_price,
  member_price,
  consumption_rate,
  ts,
  is_sale,
  is_delete,
  print_type,
  relate_id,
  ds
 FROM cmdm.dim_itm_dish
 WHERE ds = '20260409'
    AND pos_store_id = 'C13352877C000000A60000000016E000'
    AND dish_code IN (
        "100002401",
"100002402",
"100002403",
"100002411",
"100002541",
"100002542",
"100002543",
"100002544",
"90003317",
"90003317",
"90004817",
"90004893",
"90004893",
"90010700",
"90010700",
"90010700",
"90010701",
"90010701",
"90010701",
"90010702",
"90010702",
"90010702",
"90010703",
"90010703",
"90010703",
"90002332",
"90002332",
"90002332",
"90005406",
"90005406",
"90005936",
"90005936",
"90005936",
"90008824",
"90010403",
"90010573",
"90010700",
"90010700",
"90010700",
"90010701",
"90010701",
"90010701",
"90010702",
"90010702",
"90010702",
"90010703",
"90010703",
"90010703",
"90006550",
"90009202",
"90010700",
"90010700",
"90010700",
"90010701",
"90010701",
"90010701",
"90010702",
"90010702",
"90010702",
"90010703",
"90010703",
"90010703")
    ;




-- 策略路由case
SELECT
    data_time,
    store_code,
    SUM(CASE WHEN busi_type='拌饭' THEN income_tax ELSE 0 END)/1000 AS income_tax_bf
FROM argo_2.ads_trd_krywm_store_bill_df
WHERE ds = '20260410'
  AND store_code IN ('107249','102032')
GROUP BY data_time, store_code
HAVING income_tax_bf > 0;

SELECT
    store_code,
    store_old_code,
    pos_store_id,
    ds
FROM argo_2.ads_algo_gyl_base_organization_day_df
WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
  AND pos_store_id = 'E48113CE74000000DF2800000014B00B';

SELECT
    data_time,
    store_code,
    busi_type,
    income_tax
FROM argo_2.ads_trd_krywm_store_bill_df
WHERE ds = MAX_PT('argo_2.ads_trd_krywm_store_bill_df')
  AND store_code IN ('107249')
  AND busi_type = '拌饭'
ORDER BY data_time DESC;


WITH table_mx AS (
    SELECT 
        COALESCE(b.store_code,b1.store_code) AS store_code,
        COALESCE(b.pos_store_id,b1.pos_store_id) AS pos_store_id,
        a.busi_date,
        a.open_time,
        NVL(busi_table_cou,0) AS qty,
        a.ds
    FROM edw_prd.dwd_trd_pos_bill_di a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON a.store_code = b.store_code
     AND b.ds = '2026041011'
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
      ON a.store_code = b1.store_old_code
     AND b1.ds = '2026041011'
    WHERE a.ds = '20260409'
      AND pay_status = 2
      AND busi_table_cou > 0
),
wm_mx AS (
    SELECT 
        COALESCE(b.store_code,b1.store_code) AS store_code,
        COALESCE(b.pos_store_id,b1.pos_store_id) AS pos_store_id,
        data_time AS ds,
        busi_type,
        a.create_time,
        IF(a.busi_type = '下饭菜',a.income_tax/1000,0) AS income_tax_xfc,
        IF(a.busi_type = '大火锅',a.income_tax/1000,0) AS income_tax_dhg,
        IF(a.busi_type = '拌饭',a.income_tax/1000,0) AS income_tax_bf
    FROM argo_2.ads_trd_krywm_store_bill_details_df a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON a.store_code = b.store_code
     AND b.ds = '2026041011'
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
      ON a.store_code = b1.store_old_code
     AND b1.ds = '2026041011'
    WHERE a.ds = '20260409'
      AND a.income_tax > 0
),
tb_wm_old_l AS (
    SELECT
        a.pos_store_id AS shop_id,
        a.ds,
        a.open_time AS create_time,
        a.qty,
        0 AS income_tax_xfc,
        0 AS income_tax_dhg,
        0 AS income_tax_bf
    FROM table_mx a

    UNION ALL

    SELECT
        a.pos_store_id AS shop_id,
        a.ds,
        CAST(a.create_time AS DATETIME) AS create_time,
        0 AS qty,
        a.income_tax_xfc,
        a.income_tax_dhg,
        a.income_tax_bf
    FROM wm_mx a
),
tb_wm_old AS (
    SELECT
        s.pos_store_id AS shop_id,
        s.material_code,
        s.category_level2,
        b.ds,
        b.create_time,
        CASE
            WHEN s.category_level2 = '下饭菜' THEN b.income_tax_xfc
            WHEN s.category_level2 = '大火锅' THEN b.income_tax_dhg
            WHEN s.category_level2 = '拌饭' THEN b.income_tax_bf
            WHEN s.category_level2 = '外卖总营业额' THEN NVL(b.income_tax_xfc,0)+NVL(b.income_tax_dhg,0)+NVL(b.income_tax_bf,0)
            ELSE b.qty
        END AS real_qty
    FROM argo_2.dwd_jxc_consumables_strategy_deal_df s
    JOIN tb_wm_old_l b
      ON s.pos_store_id = b.shop_id
    WHERE s.ds = '2026041011'
      AND s.pos_store_id = 'E48113CE74000000DF2800000014B00B'
      AND s.material_code IN ('4064354','4064355')
),
qckc_2 AS (
    SELECT
        shop_id,
        shop_name,
        material_code,
        MIN(change_time_old_mx) AS change_time_old_mx,
        MAX(change_time_new_mx) AS change_time_new_mx
    FROM (
        SELECT
            a.shop_id,
            a.shop_name,
            a.material_code,
            a.change_time_old2 AS change_time_old_mx,
            NVL(a.change_time_old1,GETDATE()) AS change_time_new_mx
        FROM argo_2.dwd_chain_scm_material_record_df a
        WHERE ds = '20260409'
          AND a.shop_id = 'E48113CE74000000DF2800000014B00B'
          AND a.material_code IN ('4064354','4064355')
    ) t
    GROUP BY shop_id, shop_name, material_code
)
SELECT
    q.shop_id,
    q.material_code,
    t.category_level2,
    COUNT(*) AS match_cnt,
    SUM(NVL(t.real_qty,0)) AS sum_real_qty,
    MIN(t.create_time) AS min_create_time,
    MAX(t.create_time) AS max_create_time,
    q.change_time_old_mx,
    q.change_time_new_mx
FROM qckc_2 q
LEFT JOIN tb_wm_old t
  ON q.shop_id = t.shop_id
 AND q.material_code = t.material_code
 AND t.create_time > q.change_time_old_mx
 AND t.create_time < q.change_time_new_mx
GROUP BY
    q.shop_id,
    q.material_code,
    t.category_level2,
    q.change_time_old_mx,
    q.change_time_new_mx
ORDER BY q.material_code, t.category_level2;


SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  calc_log,
  err_log,
  status,
  business_type,
  ds
 FROM argo_2.ads_material_recommend_num_di
 WHERE ds = '20260410' 
    AND shopid = 'E48113CE74000000DF2800000014B00B'
    AND material_code IN ('4064354','4064355')
 ;



---
SELECT
    material_code,
    material_group_id,
    material_name,
    sap_unit_code,
    sap_unit_name,
    conversion_scale,
    dr,
    ds
FROM argo_2.src_jxc_scm_material_group_relation_df
WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
  AND material_code IN ('4064354','4064355')
ORDER BY material_code, material_group_id;

SELECT
    ds,
    pos_store_id,
    material_code,
    rn
FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df_wastage_strategy')
  AND pos_store_id = 'E48113CE74000000DF2800000014B00B'
  AND material_code IN ('4064354','4064355')
ORDER BY material_code, rn;



SELECT
    s.pos_store_id AS shop_id,
    s.material_code,
    s.category_level2 AS strategy_route_in_deal,
    f.category_level2 AS final_route
FROM argo_2.dwd_jxc_consumables_strategy_deal_df s
LEFT JOIN argo_2.dwd_small_start_inventory_df f
    ON s.pos_store_id = f.shop_id
   AND s.material_code = f.material_code
   AND f.ds = '${today}'
WHERE s.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
  AND s.pos_store_id = 'E48113CE74000000DF2800000014B00B'
  AND s.material_code IN ('4064354','4064355');






select
  ds,
  pos_store_id,
  material_code,
  category_level2
from argo_2.dwd_jxc_consumables_strategy_deal_df
 WHERE ds IN ('2026040810','2026040811','2026040910','2026040911','2026041010','2026041011')
 AND pos_store_id IN ('E48113CE74000000DF2800000014B00B','C13352877C000000A60000000016E000')
 AND material_code IN ('4064354','4064355')
  ;

SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2.dwd_small_start_inventory_df
WHERE ds IN ('20260409','20260410','20260411')
 AND shop_id IN ('E48113CE74000000DF2800000014B00B','C13352877C000000A60000000016E000')
 AND material_code IN ('4064354','4064355')
;
--没有历史拌饭营业额，这是默认路由，看看门店营业额


--
SELECT
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  real_qty_last5,
  open_num_last7,
  forecast_qty_2,
  recommendnum,
  sorting_inventory,
  change_amount,
  sorting_inventory_last1,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  safe_inventory_avg,
  forecast_inventory_avg,
  recommendnum_hc,
  status,
  real_calc_sell,
  forecast,
  recommendnum_1,
  recommendunit,
  max_qty,
  shop_id,
  source_code,
  real_inventory,
  receive,
  trans_inventory_all_real,
  trans_inventory_today,
  trans_inventory_tomorrow,
  material_replace_code,
  is_short_sku,
  expiration_date,
  max_inventory_date,
  date_of_stocking,
  non_daily_leading_time,
  recent_order_forbid_date_cnt,
  inventory_level,
  store_delivery_type,
  order_type,
  hood_sign,
  deliver_date,
  short_insurance_inventory,
  leading_time,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  sell_num_avg_begin_inventory,
  sell_num_avg_sellday,
  trans_sell_num_avg,
  spec_proportion,
  real_order_num,
  min_target_inventory,
  max_target_inventory,
  is_weekend,
  redeuce_today,
  is_thaw_time,
  is_chao_ma,
  forecast_today,
  forecast_tomorrow,
  forecast_after_tomorrow,
  rule_value,
  beginning_inventory,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  turnover_day,
  data_status,
  replace_material_status,
  area,
  order_inspection,
  is_distribute,
  if_manual_buffer,
  forecast_today_4,
  forecast_today_5,
  forecast_today_6,
  forecast_today_7,
  forecast_yesterday,
  calc_date_sale_log,
  foc_rate,
  hood_order_type,
  order_real_json,
  min_quantity,
  final_date,
  limit_quantity_day,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  today_plan_shipment,
  recent_delivery_date,
  recent_ship_num,
  recent_delivery_date1,
  open_store_type,
  days_since_inventory,
  days_since_opengoods,
  recent_open_days,
  count_is_normal,
  is_new_type,
  theory_stock,
  onthewaynum,
  day_diff,
  base_recommend1,
  base_recommend_count,
  strategy_his_sales,
  wastage,
  yc_brand_code,
  yc_brand_name,
  wastage_type,
  ds
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026041011' 
 AND shop_id IN ('E48113CE74000000DF2800000014B00B','C13352877C000000A60000000016E000')
 AND material_code IN ('4064354','4064355')
 
 
 ;





--日均开货异常case

select
  ds,
  pos_store_id,
  material_code,
  category_level2
from argo_2.dwd_jxc_consumables_strategy_deal_df
where ds IN ('2026040910','2026040911','2026040914','2026040915','2026041010','2026041011','2026041014','2026041015')
  and pos_store_id = 'C133527B74000000A60000000016E000'
  and material_code = '4063256'
  ;


SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  ds
 FROM argo_2.dwd_small_start_inventory_df
WHERE ds IN ('20260409','20260410')
AND shop_name LIKE '%北京二十二店%'
AND material_code IN ('4063256')

 ;


SELECT
  shop_id,
  shop_name,
  material_code,
  set_low_goods_arrived,
  set_tall_goods_arrived,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  ds
FROM argo_2.dws_chain_scm_material_wlj_dwl_df
WHERE ds IN ('20260409','20260410')
AND shop_name LIKE '%北京二十二店%'
AND material_code IN ('4063256')
 ;



SELECT
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  recommendnum,
  change_amount,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  status,
  real_calc_sell,
  recommendnum_1,
  recommendunit,
  max_qty,
  shop_id,
  source_code,
  real_inventory,
  receive,
  expiration_date,
  max_inventory_date,
  recent_order_forbid_date_cnt,
  inventory_level,
  order_type,
  hood_sign,
  deliver_date,
  leading_time,
  trans_sell_num_avg,
  spec_proportion,
  min_target_inventory,
  max_target_inventory,
  rule_value,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  data_status,
  replace_material_status,
  is_distribute,
  if_manual_buffer,
  calc_date_sale_log,
  foc_rate,
  final_date,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  count_is_normal,
  wastage,
  wastage_type,
  ds
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds IN ('2026040910','2026040911','2026040914','2026040915','2026041010','2026041011','2026041014','2026041015')
AND store_name LIKE '%北京二十二店%'
AND material_code IN ('4063256')
ORDER BY ds
;







--消耗品消耗量极端异常数据case
SELECT
    shop_id,
    shop_name,
    material_code,
    new_amount,
    so_far_amount,
    so_far_real_qty,
    one_table_use,
    calc_inventory   -- 顺便把理论库存一起查
FROM argo_2.dwd_small_start_inventory_df
WHERE ds ='20260407' 
AND shop_name LIKE '%深圳十八店%'
AND material_code IN ('4765072','4041933');


SELECT
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  recommendnum,
  sorting_inventory,
  change_amount,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  recommendnum_hc,
  status,
  real_calc_sell,
  recommendnum_1,
  recommendunit,
  max_qty,
  shop_id,
  source_code,
  real_inventory,
  receive,
  trans_inventory_all_real,
  trans_inventory_today,
  trans_inventory_tomorrow,
  expiration_date,
  max_inventory_date,
  recent_order_forbid_date_cnt,
  inventory_level,
  order_type,
  hood_sign,
  deliver_date,
  leading_time,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  sell_num_avg_begin_inventory,
  sell_num_avg_sellday,
  trans_sell_num_avg,
  spec_proportion,
  min_target_inventory,
  max_target_inventory,
  is_weekend,
  is_thaw_time,
  rule_value,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  turnover_day,
  data_status,
  replace_material_status,
  is_distribute,
  if_manual_buffer,
  forecast_today_4,
  forecast_today_5,
  forecast_today_6,
  forecast_today_7,
  forecast_yesterday,
  calc_date_sale_log,
  foc_rate,
  hood_order_type,
  min_quantity,
  final_date,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  today_plan_shipment,
  count_is_normal,
  future_onthewaynum,
  day_diff,
  base_recommend1,
  base_recommend_count,
  strategy_his_sales,
  wastage,
  yc_brand_code,
  yc_brand_name,
  wastage_type,
  predict_order,
  ds
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds = '2026040711' 
AND store_name LIKE '%深圳十八店%'
AND material_code IN ('4765072','4041933');





---可用库存case
SELECT
  pos_store_id,
  store_code,
  shop_name,
  store_status_code,
  material_code,
  material_name,
  material_base_unit_code,
  material_base_unit_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name,
  stock_days,
  inventory,
  material_unit_x,
  fc_list,
  moq,
  real_inventory,
  material_unit_y,
  dish_status,
  avg_hight_dailysales,
  avg_low_dailysales,
  max_qty,
  inventory_y,
  final_inventory,
  if_clutter,
  order_freq,
  max_target_inventory,
  min_target_inventory,
  sales_inventory,
  ds
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026040311'
 AND  shop_name LIKE '%深圳九店%'
 AND material_code = '4048927'
 ;

--
SELECT
  shop_id,
  material_code,
  should_inventory_num,
  should_inventory_cust_num,
  bi_time,
  ds
FROM alg_prd.ads_small_scm_should_inventory_bi_di
WHERE ds = '20260403' 
AND  shop_id = 'C13353E6EC000000A60000000016E000'
AND material_code = '4048927'
 ;

--
SELECT
  pos_store_id,
  store_code,
  store_name,
  material_code,
  material_name,
  receive,
  sell,
  recommend_list,
  sale_out_list,
  inventory,
  trans_inventory,
  out_sale,
  residue,
  material_unit,
  ds
 FROM argo_2.dwd_jxc_sale_stock_change_base_hf
 WHERE ds = '2026040311'
 AND  pos_store_id = 'C13353E6EC000000A60000000016E000'
AND material_code = '4048927'
 ; 

--
SELECT
  shop_code,
  shop_id,
  material_code,
  material_unit_code,
  surplus_available_stock,
  available_stock,
  ds
 FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
 WHERE ds = '2026040311' 
 AND  shop_id = 'C13353E6EC000000A60000000016E000'
AND material_code = '4048927'
; 

--
SELECT
  store_code,
  material_code,
  surplus_available_stock,
  available_stock,
  source,
  change_time,
  material_unit_code,
  pos_store_id,
  material_name,
  material_unit_name,
  ds
 FROM argo_2.dwd_stock_goods_inventory_snapshot_di
 WHERE ds = '2026040312' 
 AND  store_code = '104054'
 AND material_code = '4048927'
; 






--北京八十二店 4062053 单晶冰糖（盛汁品，1KG*16包/箱）物料从3月17日加入智能以来，一直到26日，都没有计算出消耗量

--直接核查负消耗三要素：期初 + 收货 - 期末
set odps.sql.type.system.odps2 = true;

WITH inv_window AS (
    SELECT
        shop_id,
        shop_name,
        material_code,
        MAX(change_time_old2) AS begin_time,
        MAX(change_time_old1) AS end_time
    FROM argo_2.dwd_chain_scm_material_record_df
    WHERE ds = '20260325'
      AND shop_id = '45E66B47D4F7EC3C000163E06011D03D'
      AND material_code = '4062053'
      AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
    GROUP BY shop_id, shop_name, material_code
),
begin_inv AS (
    SELECT
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.change_time,
        a.new_amount AS begin_qty
    FROM argo_2.dwd_chain_scm_material_record_df a
    JOIN inv_window w
      ON a.shop_id = w.shop_id
     AND a.material_code = w.material_code
     AND a.change_time = w.begin_time
    WHERE a.ds = '20260325'
      AND a.change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
),
end_inv AS (
    SELECT
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.change_time,
        a.new_amount AS end_qty
    FROM argo_2.dwd_chain_scm_material_record_df a
    JOIN inv_window w
      ON a.shop_id = w.shop_id
     AND a.material_code = w.material_code
     AND a.change_time = w.end_time
    WHERE a.ds = '20260325'
      AND a.change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
),
recv AS (
    SELECT
        a.shop_id,
        a.shop_name,
        a.material_code,
        SUM(a.change_amount) AS recv_qty
    FROM argo_2.dwd_chain_scm_material_record_df a
    JOIN inv_window w
      ON a.shop_id = w.shop_id
     AND a.material_code = w.material_code
    WHERE a.ds = '20260325'
      AND a.change_type = 'ADD_ORDER_GOODS'
      AND a.change_time >= w.begin_time
      AND a.change_time <= w.end_time
    GROUP BY a.shop_id, a.shop_name, a.material_code
)
SELECT
    w.shop_id,
    w.shop_name,
    w.material_code,
    w.begin_time,
    w.end_time,
    b.begin_qty,
    NVL(r.recv_qty,0) AS recv_qty,
    e.end_qty,
    NVL(b.begin_qty,0) + NVL(r.recv_qty,0) - NVL(e.end_qty,0) AS calc_change_amount
FROM inv_window w
LEFT JOIN begin_inv b
  ON w.shop_id = b.shop_id
 AND w.material_code = b.material_code
LEFT JOIN end_inv e
  ON w.shop_id = e.shop_id
 AND w.material_code = e.material_code
LEFT JOIN recv r
  ON w.shop_id = r.shop_id
 AND w.material_code = r.material_code;



--'对账' sql
set odps.sql.type.system.odps2 = true;

WITH qckc AS (
    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期初库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_df AS a
    WHERE ds = '20260326'
      AND shop_id = '45E66B47D4F7EC3C000163E06011D03D'
      AND material_code = '4062053'
      AND change_time = change_time_old2
      AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')

    UNION ALL

    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期末库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_df AS a
    WHERE ds = '20260326'
      AND shop_id = '45E66B47D4F7EC3C000163E06011D03D'
      AND material_code = '4062053'
      AND change_time = NVL(a.change_time_old1,GETDATE())
      AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')

    UNION ALL

    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,MAX(IF(rn_old = 1,old_amount,0)) AS new_amount_old
        ,MAX(IF(rn_new = 1,new_amount,0)) AS new_amount_new
        ,'期间收货' AS change_type
        ,MIN(busi_date) AS change_time_old
        ,MAX(busi_date) AS change_time_new
        ,MIN(change_time) AS change_time_old_mx
        ,MAX(change_time) AS change_time_new_mx
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,material_unit_code
            ,a.change_time
            ,ROW_NUMBER() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,ROW_NUMBER() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_df AS a
        WHERE ds = '20260326'
          AND shop_id = '45E66B47D4F7EC3C000163E06011D03D'
          AND material_code = '4062053'
          AND change_type IN ('ADD_ORDER_GOODS')
          AND a.change_time >= NVL(a.change_time_old2,TO_DATE('20250101', 'yyyymmdd'))
          AND a.change_time <= NVL(a.change_time_old1,GETDATE())
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code,material_unit_code
),
qc_1 AS (
    SELECT shop_id,material_code,change_time_old,new_amount_old,change_time_old_mx
    FROM qckc
    WHERE change_type = '期初库存'
),
qc AS (
    SELECT shop_id,material_code,change_time_old,new_amount_old,change_time_old_mx
    FROM qckc
    WHERE change_type = '期间收货'
      AND NOT EXISTS (
          SELECT 1 FROM qc_1
          WHERE qc_1.shop_id = qckc.shop_id
            AND qc_1.material_code = qckc.material_code
      )
    UNION ALL
    SELECT shop_id,material_code,change_time_old,new_amount_old,change_time_old_mx
    FROM qc_1
),
qm_1 AS (
    SELECT shop_id,material_code,change_time_new,new_amount_new,change_time_new_mx
    FROM qckc
    WHERE change_type = '期末库存'
),
qm AS (
    SELECT shop_id,material_code,change_time_new,new_amount_new,change_time_new_mx
    FROM qckc
    WHERE change_type = '期间收货'
      AND NOT EXISTS (
          SELECT 1 FROM qm_1
          WHERE qm_1.shop_id = qckc.shop_id
            AND qm_1.material_code = qckc.material_code
      )
    UNION ALL
    SELECT shop_id,material_code,change_time_new,new_amount_new,change_time_new_mx
    FROM qm_1
),
qckc_2 AS (
    SELECT a.shop_id
        ,a.shop_name
        ,a.material_code
        ,material_unit_code
        ,MAX(qc.new_amount_old) AS old_amount
        ,MAX(NVL(qc.new_amount_old,0))
         + SUM(IF(change_type = '期间收货',change_amount,0))
         - MAX(NVL(qm.new_amount_new,0)) AS change_amount
        ,MAX(IF(qm.new_amount_new < 0,0,qm.new_amount_new)) AS new_amount
        ,MIN(qc.change_time_old_mx) AS change_time_old_mx
        ,MAX(qm.change_time_new_mx) AS change_time_new_mx
    FROM qckc AS a
    LEFT JOIN qc
      ON a.shop_id = qc.shop_id
     AND a.material_code = qc.material_code
    LEFT JOIN qm
      ON a.shop_id = qm.shop_id
     AND a.material_code = qm.material_code
    GROUP BY a.shop_id,a.shop_name,a.material_code,material_unit_code
)

SELECT
    'qckc_2' AS src,
    shop_id,
    shop_name,
    material_code,
    material_unit_code,
    old_amount,
    change_amount,
    new_amount,
    change_time_old_mx,
    change_time_new_mx,
    CAST(NULL AS STRING) AS ds
FROM qckc_2

UNION ALL

SELECT
    'result_table' AS src,
    shop_id,
    shop_name,
    material_code,
    material_unit_code,
    CAST(NULL AS DOUBLE) AS old_amount,
    CAST(change_amount AS DOUBLE) AS change_amount,  -- 新增类型转换
    CAST(new_amount AS DOUBLE) AS new_amount,        -- 新增类型转换
    change_time_old,
    change_time_new,
    ds
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '20260326'
  AND shop_id = '45E66B47D4F7EC3C000163E06011D03D'
  AND material_code = '4062053';


--理论库存case
SELECT
    shop_id,
    shop_name,
    material_code,
    new_amount,
    so_far_amount,
    so_far_real_qty,
    one_table_use,
    calc_inventory   -- 顺便把理论库存一起查
FROM argo_2.dwd_small_start_inventory_df
WHERE ds IN ('20260405','20260406') 
AND shop_name LIKE '%北京二十八店%'
AND material_code IN ('4042142','1013398');



--4)
SELECT
    shop_name,
    shop_id,
    material_code,
    parent_category_name,
    day_diff,
    one_table_use,
    found_inventory,
    final_inventory,
    ROUND(found_inventory * 1.1, 6) AS calc_final_by_rule,
    top_table2,
    low_table2,
    ROUND(NVL(top_table2,0) + NVL(low_table2,0), 6) AS peak_sum
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '20260324'
  AND shop_name LIKE '%深圳十七店%'
  AND shop_id = 'CE10F185480000008BE0000000140020'
  AND material_code = '4062053';

---3）
WITH base AS (
    -- 这里直接复用上面那条 SQL 中的 table_old / bhts / fn_d 三个 CTE
    -- 保持不变
    SELECT
        f.ds,
        f.real_qty
    FROM table_old f
    JOIN fn_d d
      ON f.shop_id = d.pos_store_id
     AND f.material_code = d.material_code
    JOIN bhts b
      ON f.shop_id = b.pos_store_id
     AND f.material_code = b.material_code
    WHERE f.ds >= d.final_date
      AND f.ds < TO_CHAR(DATEADD(TO_DATE(d.final_date,'yyyymmdd'), b.day_diff, 'dd'),'yyyymmdd')
      AND f.category_level2 = '桌均'
),
dt_q AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = '20260324'
      AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '20260122'
      AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '20260407'
),
x_n AS (
    SELECT
        a.ts_store_code AS store_code,
        a.forecast_date AS data_time,
        a.type AS busi_type,
        a.forecast_turnover AS income_tax,
        b.income_tax_all
    FROM alg_prd.dwd_algo_takeout_forecast_di a
    LEFT JOIN (
        SELECT ts_store_code, forecast_date, SUM(forecast_turnover) AS income_tax_all
        FROM alg_prd.dwd_algo_takeout_forecast_di
        WHERE ds = '20260324'
        GROUP BY ts_store_code, forecast_date
    ) b
      ON a.ts_store_code = b.ts_store_code
     AND a.forecast_date = b.forecast_date
    WHERE a.ds = '20260324'
      AND a.forecast_date >= '20260324'
),
dt_q_low AS (
    SELECT
        dt_q.data_time,
        NVL(l.store_code,n.store_code) AS store_code,
        NVL(l.busi_type,n.busi_type) AS busi_type,
        NVL(l.income_tax,n.income_tax)/1000 AS income_tax,
        NVL(l.income_tax_all,n.income_tax_all)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN argo_2.ads_trd_krywm_store_bill_df l
      ON dt_q.data_time = l.data_time
     AND l.ds = '20260324'
    LEFT JOIN x_n n
      ON dt_q.data_time = n.data_time
),
dt_q_new AS (
    SELECT
        dt_q.data_time,
        dt_q.store_code,
        l1.income_tax AS income_tax_xfc,
        l2.income_tax AS income_tax_dhg,
        l3.income_tax AS income_tax_bf,
        dt_q.income_tax_all
    FROM (
        SELECT data_time, store_code, income_tax_all
        FROM dt_q_low
        GROUP BY data_time, store_code, income_tax_all
    ) dt_q
    LEFT JOIN dt_q_low l1
      ON dt_q.data_time = l1.data_time
     AND dt_q.store_code = l1.store_code
     AND l1.busi_type = '下饭菜'
    LEFT JOIN dt_q_low l2
      ON dt_q.data_time = l2.data_time
     AND dt_q.store_code = l2.store_code
     AND l2.busi_type = '大火锅'
    LEFT JOIN dt_q_low l3
      ON dt_q.data_time = l3.data_time
     AND dt_q.store_code = l3.store_code
     AND l3.busi_type = '拌饭'
),
for_tb AS (
    SELECT
        COALESCE(b.store_code,b1.store_code) AS store_code,
        COALESCE(b.pos_store_id,b1.pos_store_id) AS pos_store_id,
        a.ds,
        SUM(forecast_qty) AS forecast_qty,
        SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON a.store_code = b.store_code
     AND b.ds = '2026032411'
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
      ON a.store_code = b1.store_old_code
     AND b1.ds = '2026032411'
    WHERE a.ds >= '20260122'
      AND a.model = 'final'
      AND COALESCE(b.pos_store_id,b1.pos_store_id) IS NOT NULL
    GROUP BY COALESCE(b.store_code,b1.store_code), COALESCE(b.pos_store_id,b1.pos_store_id), a.ds

    UNION ALL

    SELECT
        a.store_code,
        a.pos_store_id,
        a.forecast_date AS ds,
        a.forecast_qty,
        b.table_num AS real_qty
    FROM (
        SELECT store_code,shop_id,pos_store_id,forecast_date,SUM(forecast_qty) AS forecast_qty
        FROM argo_2.dwd_algo_table_forecast_day_di
        WHERE ds = '20260324'
        GROUP BY store_code,shop_id,pos_store_id,forecast_date

        UNION ALL

        SELECT store_code,shop_id,pos_store_id,forecast_date,SUM(forecast_qty) AS forecast_qty
        FROM argo_2.dwd_algo_table_forecast_day_di
        WHERE ds < '20260324'
          AND ds >= '20260122'
          AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
        GROUP BY store_code,shop_id,pos_store_id,forecast_date
    ) a
    LEFT JOIN uds.ads_trd_yqkr_daily_report_di b
      ON a.shop_id = b.shop_id
     AND a.forecast_date = b.ds
     AND b.ds >= '20260122'
),
table_old_l AS (
    SELECT
        a.pos_store_id AS shop_id,
        a.ds,
        forecast_qty,
        real_qty,
        dt_q_new.income_tax_xfc,
        dt_q_new.income_tax_dhg,
        dt_q_new.income_tax_bf,
        dt_q_new.income_tax_all,
        CASE
            WHEN c.date_attribute = '2' THEN 2
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
        END AS date_attribute
    FROM for_tb a
    JOIN argo_2.ads_alg_ieos_marketing_calendar_df c
      ON REPLACE(SUBSTR(c.use_date,1,10),'-','') = a.ds
     AND c.ds = '20260324'
    LEFT JOIN dt_q_new
      ON dt_q_new.store_code = a.store_code
     AND dt_q_new.data_time = a.ds
    WHERE a.pos_store_id = 'CE10F185480000008BE0000000140020'
    GROUP BY
        a.pos_store_id, a.ds, forecast_qty, real_qty,
        dt_q_new.income_tax_xfc, dt_q_new.income_tax_dhg,
        dt_q_new.income_tax_bf, dt_q_new.income_tax_all,
        CASE
            WHEN c.date_attribute = '2' THEN 2
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
        END
),
table_old AS (
    SELECT
        a.pos_store_id AS shop_id,
        a.store_code,
        a.material_code,
        b.ds,
        a.category_level2,
        CASE
            WHEN a.category_level2 = '下饭菜' THEN b.income_tax_xfc
            WHEN a.category_level2 = '大火锅' THEN b.income_tax_dhg
            WHEN a.category_level2 = '拌饭' THEN b.income_tax_bf
            WHEN a.category_level2 = '外卖总营业额' THEN b.income_tax_all
            ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty)
        END AS real_qty,
        b.date_attribute
    FROM argo_2.dwd_jxc_consumables_strategy_deal_df a
    JOIN table_old_l b
      ON a.pos_store_id = b.shop_id
    WHERE a.ds = '2026032411'
      AND a.pos_store_id = 'CE10F185480000008BE0000000140020'
      AND a.material_code = '4062053'
),
bhts AS (
    SELECT
        pos_store_id,
        material_code,
        GET_JSON_OBJECT(order_date, '$[0]') AS start_date,
        NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start,
        NVL(DATEDIFF(
            TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'),'yyyymmdd'),
            TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'),'yyyymmdd'),
            'dd'
        ),90) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) = '20260324'
      AND ds LIKE '%10'
      AND GET_JSON_OBJECT(order_date, '$[0]') = '20260324'
      AND pos_store_id = 'CE10F185480000008BE0000000140020'
      AND material_code = '4062053'
),
fn_d AS (
    SELECT
        'CE10F185480000008BE0000000140020' AS pos_store_id,
        '4062053' AS material_code,
        '20260326' AS final_date,
        '20260325' AS final_date_old
)

SELECT
    COUNT(*) AS day_cnt,
    SUM(real_qty) AS t_final_qty
FROM base;

---2）
WITH dt_q AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = '20260324'
      AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '20260122'
      AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '20260407'
),
x_n AS (
    SELECT
        a.ts_store_code AS store_code,
        a.forecast_date AS data_time,
        a.type AS busi_type,
        a.forecast_turnover AS income_tax,
        b.income_tax_all
    FROM alg_prd.dwd_algo_takeout_forecast_di a
    LEFT JOIN (
        SELECT ts_store_code, forecast_date, SUM(forecast_turnover) AS income_tax_all
        FROM alg_prd.dwd_algo_takeout_forecast_di
        WHERE ds = '20260324'
        GROUP BY ts_store_code, forecast_date
    ) b
      ON a.ts_store_code = b.ts_store_code
     AND a.forecast_date = b.forecast_date
    WHERE a.ds = '20260324'
      AND a.forecast_date >= '20260324'
),
dt_q_low AS (
    SELECT
        dt_q.data_time,
        NVL(l.store_code,n.store_code) AS store_code,
        NVL(l.busi_type,n.busi_type) AS busi_type,
        NVL(l.income_tax,n.income_tax)/1000 AS income_tax,
        NVL(l.income_tax_all,n.income_tax_all)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN argo_2.ads_trd_krywm_store_bill_df l
      ON dt_q.data_time = l.data_time
     AND l.ds = '20260324'
    LEFT JOIN x_n n
      ON dt_q.data_time = n.data_time
),
dt_q_new AS (
    SELECT
        dt_q.data_time,
        dt_q.store_code,
        l1.income_tax AS income_tax_xfc,
        l2.income_tax AS income_tax_dhg,
        l3.income_tax AS income_tax_bf,
        dt_q.income_tax_all
    FROM (
        SELECT data_time, store_code, income_tax_all
        FROM dt_q_low
        GROUP BY data_time, store_code, income_tax_all
    ) dt_q
    LEFT JOIN dt_q_low l1
      ON dt_q.data_time = l1.data_time
     AND dt_q.store_code = l1.store_code
     AND l1.busi_type = '下饭菜'
    LEFT JOIN dt_q_low l2
      ON dt_q.data_time = l2.data_time
     AND dt_q.store_code = l2.store_code
     AND l2.busi_type = '大火锅'
    LEFT JOIN dt_q_low l3
      ON dt_q.data_time = l3.data_time
     AND dt_q.store_code = l3.store_code
     AND l3.busi_type = '拌饭'
),
for_tb AS (
    SELECT
        COALESCE(b.store_code,b1.store_code) AS store_code,
        COALESCE(b.pos_store_id,b1.pos_store_id) AS pos_store_id,
        a.ds,
        SUM(forecast_qty) AS forecast_qty,
        SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON a.store_code = b.store_code
     AND b.ds = '2026032411'
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
      ON a.store_code = b1.store_old_code
     AND b1.ds = '2026032411'
    WHERE a.ds >= '20260122'
      AND a.model = 'final'
      AND COALESCE(b.pos_store_id,b1.pos_store_id) IS NOT NULL
    GROUP BY COALESCE(b.store_code,b1.store_code), COALESCE(b.pos_store_id,b1.pos_store_id), a.ds

    UNION ALL

    SELECT
        a.store_code,
        a.pos_store_id,
        a.forecast_date AS ds,
        a.forecast_qty,
        b.table_num AS real_qty
    FROM (
        SELECT store_code,shop_id,pos_store_id,forecast_date,SUM(forecast_qty) AS forecast_qty
        FROM argo_2.dwd_algo_table_forecast_day_di
        WHERE ds = '20260324'
        GROUP BY store_code,shop_id,pos_store_id,forecast_date

        UNION ALL

        SELECT store_code,shop_id,pos_store_id,forecast_date,SUM(forecast_qty) AS forecast_qty
        FROM argo_2.dwd_algo_table_forecast_day_di
        WHERE ds < '20260324'
          AND ds >= '20260122'
          AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
        GROUP BY store_code,shop_id,pos_store_id,forecast_date
    ) a
    LEFT JOIN uds.ads_trd_yqkr_daily_report_di b
      ON a.shop_id = b.shop_id
     AND a.forecast_date = b.ds
     AND b.ds >= '20260122'
),
table_old_l AS (
    SELECT
        a.pos_store_id AS shop_id,
        a.ds,
        forecast_qty,
        real_qty,
        dt_q_new.income_tax_xfc,
        dt_q_new.income_tax_dhg,
        dt_q_new.income_tax_bf,
        dt_q_new.income_tax_all,
        CASE
            WHEN c.date_attribute = '2' THEN 2
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
        END AS date_attribute
    FROM for_tb a
    JOIN argo_2.ads_alg_ieos_marketing_calendar_df c
      ON REPLACE(SUBSTR(c.use_date,1,10),'-','') = a.ds
     AND c.ds = '20260324'
    LEFT JOIN dt_q_new
      ON dt_q_new.store_code = a.store_code
     AND dt_q_new.data_time = a.ds
    WHERE a.pos_store_id = 'CE10F185480000008BE0000000140020'
    GROUP BY
        a.pos_store_id, a.ds, forecast_qty, real_qty,
        dt_q_new.income_tax_xfc, dt_q_new.income_tax_dhg,
        dt_q_new.income_tax_bf, dt_q_new.income_tax_all,
        CASE
            WHEN c.date_attribute = '2' THEN 2
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
            WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
        END
),
table_old AS (
    SELECT
        a.pos_store_id AS shop_id,
        a.store_code,
        a.material_code,
        b.ds,
        a.category_level2,
        CASE
            WHEN a.category_level2 = '下饭菜' THEN b.income_tax_xfc
            WHEN a.category_level2 = '大火锅' THEN b.income_tax_dhg
            WHEN a.category_level2 = '拌饭' THEN b.income_tax_bf
            WHEN a.category_level2 = '外卖总营业额' THEN b.income_tax_all
            ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty)
        END AS real_qty,
        b.date_attribute
    FROM argo_2.dwd_jxc_consumables_strategy_deal_df a
    JOIN table_old_l b
      ON a.pos_store_id = b.shop_id
    WHERE a.ds = '2026032411'
      AND a.pos_store_id = 'CE10F185480000008BE0000000140020'
      AND a.material_code = '4062053'
),
bhts AS (
    SELECT
        pos_store_id,
        material_code,
        GET_JSON_OBJECT(order_date, '$[0]') AS start_date,
        NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start,
        NVL(DATEDIFF(
            TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'),'yyyymmdd'),
            TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'),'yyyymmdd'),
            'dd'
        ),90) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) = '20260324'
      AND ds LIKE '%10'
      AND GET_JSON_OBJECT(order_date, '$[0]') = '20260324'
      AND pos_store_id = 'CE10F185480000008BE0000000140020'
      AND material_code = '4062053'
),
fn_d AS (
    SELECT
        'CE10F185480000008BE0000000140020' AS pos_store_id,
        '4062053' AS material_code,
        '20260326' AS final_date,
        '20260325' AS final_date_old
)
SELECT
    f.ds,
    f.date_attribute,
    f.category_level2,
    f.real_qty
FROM table_old f
JOIN fn_d d
  ON f.shop_id = d.pos_store_id
 AND f.material_code = d.material_code
JOIN bhts b
  ON f.shop_id = b.pos_store_id
 AND f.material_code = b.material_code
WHERE f.ds >= d.final_date
  AND f.ds < TO_CHAR(DATEADD(TO_DATE(d.final_date,'yyyymmdd'), b.day_diff, 'dd'),'yyyymmdd')
ORDER BY f.ds, f.category_level2;


--1）
SELECT
    ds,
    shop_name,
    shop_id,
    material_code,
    parent_category_name,
    start_date,
    day_diff,
    one_table_use,
    found_inventory,
    final_inventory,
    top_table2,
    low_table2,
    NVL(top_table2,0) + NVL(low_table2,0) AS peak_sum,
    ROUND(final_inventory / 1.1, 6) AS final_back_found,
    ROUND(final_inventory / NULLIF(NVL(top_table2,0) + NVL(low_table2,0),0), 6) AS final_vs_peak_ratio
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '20260324'
  AND shop_name LIKE '%深圳十七店%'
  AND shop_id = 'CE10F185480000008BE0000000140020'
  AND material_code = '4062053';

--最终
SELECT shop_id
     , shop_name
     , parent_category_name
     , material_code
     , start_date
     , day_diff
     , t_day_qty
     , t_bhts_qty
     , one_table_use
     , found_inventory
     , final_inventory
     , top_table2
     , low_table2
     , re_top_table2
     , re_low_table2
     , top_table2 + low_table2 AS peak_sum
     , CASE 
         WHEN low_table2 + top_table2 > 0 THEN final_inventory / (top_table2 + low_table2)
         ELSE NULL
       END AS final_vs_peak_ratio
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '20260324'
  AND shop_name LIKE '深圳十七店'
  AND material_code = '4062053';

--点4
SELECT shop_id
     , shop_name
     , material_code
     , one_table_use
     , top_avg_table
     , low_avg_table
     , t_final_qty
     , found_inventory
     , final_inventory
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = '20260324'
  AND shop_id = 'CE10F185480000008BE0000000140020'
  AND material_code = '4062053';



--点3
WITH fn_d AS (
    SELECT 'CE10F185480000008BE0000000140020' AS shop_id, '4062053' AS material_code, '20260326' AS final_date, 2 AS day_diff
),
table_old_l AS (
SELECT a.pos_store_id AS shop_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM for_tb AS a 
JOIN argo_2.ads_alg_ieos_marketing_calendar_df AS c
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
AND c.ds = '20260324'
LEFT JOIN dt_q_new
  ON dt_q_new.store_code = a.store_code
  AND dt_q_new.data_time = a.ds
WHERE a.pos_store_id IS NOT NULL
GROUP BY a.pos_store_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END
        ),
table_old AS (
    SELECT a.pos_store_id AS shop_id
         , a.material_code
         , b.ds
         , CASE
             WHEN category_level2 = '下饭菜' THEN income_tax_xfc
             WHEN category_level2 = '大火锅' THEN income_tax_dhg
             WHEN category_level2 = '拌饭' THEN income_tax_bf
             WHEN category_level2 = '外卖总营业额' THEN income_tax_all
             ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty)
           END AS real_qty
         , b.date_attribute
    FROM argo_2.dwd_jxc_consumables_strategy_deal_df a
    JOIN table_old_l b
      ON a.pos_store_id = b.shop_id
    WHERE a.ds = '2026032411'
      AND a.pos_store_id = 'CE10F185480000008BE0000000140020'
      AND a.material_code = '4062053'
)
SELECT ds
     , date_attribute
     , real_qty
FROM table_old t
JOIN fn_d f
  ON t.shop_id = f.shop_id
 AND t.material_code = f.material_code
WHERE t.ds >= f.final_date
  AND t.ds < TO_CHAR(DATEADD(TO_DATE(f.final_date,'yyyymmdd'),f.day_diff,'dd'),'yyyymmdd')
ORDER BY ds;







--点2
SELECT pos_store_id
     , material_code
     , GET_JSON_OBJECT(order_date, '$[0]') AS start_date
     , GET_JSON_OBJECT(order_date, '$[1]') AS end_date
     , NVL(DATEDIFF(
           TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'),'yyyymmdd'),
           TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'),'yyyymmdd'),
           'dd'
       ),90) AS day_diff
FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
WHERE SUBSTR(ds,1,8) = '20260324'
  AND ds LIKE '%10'
  AND GET_JSON_OBJECT(order_date, '$[0]') = '20260324'
  AND pos_store_id = 'CE10F185480000008BE0000000140020'
  AND material_code = '4062053';
--点1
WITH qckc_2 AS (
    SELECT shop_id, shop_name, material_code
    FROM argo_2.dwd_small_start_inventory_df
    WHERE ds = '20260324'
      AND shop_name LIKE '深圳十七店'
      AND material_code = '4062053'
),
fn_d AS (
    SELECT q.shop_id AS pos_store_id
        ,q.material_code
        ,IF(
            SUBSTR('2026032411',1,8) = '20260324',
            NVL(a.final_date,'20260326'),
            IF(a.final_date IS NULL,'20260326',
               TO_CHAR(DATEADD(TO_DATE(a.final_date,'yyyymmdd'),1,'dd'),'yyyymmdd'))
        ) AS final_date
        ,IF(
            SUBSTR('2026032411',1,8) = '20260324',
            TO_CHAR(DATEADD(TO_DATE(NVL(a.final_date,'20260326'),'yyyymmdd'),-1,'dd'),'yyyymmdd'),
            IF(a.final_date IS NULL,'20260325',a.final_date)
        ) AS final_date_old
    FROM qckc_2 q
    LEFT JOIN argo_2.ads_algo_strategy_final_date_df a
      ON q.shop_id = a.pos_store_id
     AND q.material_code = a.material_code
     AND a.ds = '2026032411'
)
SELECT * FROM fn_d;


-------- 3.89 case--------
SELECT
	store_code,
	store_name,
	parent_category_name,
	parent_category_id,
	category_name,
	category_id,
	material_code,
	material_name,
	recommendnum,
	sorting_inventory,
	change_amount,
	sorting_inventory_last1,
	change_amount_last1,
	open_num_low,
	open_num_high,
	material_base_unit_code,
	material_base_unit_name,
	safe_inventory,
	surplus_available_stock,
	version,
	status,
	recent_order_forbid_date_cnt,
	inventory_level,
	store_delivery_type,
	order_type,
	hood_sign,
	deliver_date,
	short_insurance_inventory,
	theory_stock,
	strategy_his_sales,
	wastage,
	wastage_type,
	predict_order,
	ds
--FROM argo_2.dwd_algo_material_recommend_check_df
FROM argo_2.ads_algo_material_recommend_check_df
WHERE ds = '2026040611' 
AND store_name LIKE '%北京二十八店%'
AND parent_category_name LIKE '%果蔬%';




SELECT
  pos_store_id,
  store_code,
  dish_type_children_code,
  dish_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  ds
 FROM argo_2.dwd_dish_new_final_df
 WHERE ds = '20260406' 
 AND dish_unicode IN ('1021440','1021489','1021490','1021491','1021492','1021493')
 ;


set odps.sql.type.system.odps2 = true;


set odps.sql.hive.compatible=true;
with guqing as
(select adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time)) as all_day_guqing_time
from uds.ads_itm_sell_out_increase_di
where ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
and ds <= '${today}'
AND (unix_timestamp(cancle_time) - unix_timestamp(create_time)) > 1200
GROUP BY adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time))
)

,daily_guqing AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_code
    FROM guqing
)
, everyday_guqing as (
SELECT 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name,
    COUNT(*) as days_count
FROM daily_guqing dg
JOIN (
    SELECT DISTINCT store_code, store_name, dish_code, dish_name
    FROM guqing
) info ON dg.store_code = info.store_code AND dg.dish_code = info.dish_code
GROUP BY 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name
HAVING COUNT(*) >= 8
ORDER BY days_count DESC
)

,--实际桌数数据
real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
GROUP BY store_code,ds,data_time
)
----桌数详细开台时间
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
    GROUP BY store_code,open_time,busi_table_cou
)
,sale_num as ( --店菜品的近15天销售明细数据
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = '${bizdate}'
and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
)

SELECT shop_id,shop_name,dish_name,dish_code,dish_unicode,dish_id
FROM sale_num
WHERE dish_unicode IN ('1021440','1021489','1021490','1021491','1021492','1021493');



-- 北京六十一店外卖物料显示菜品未售卖
set odps.sql.select.output.showcolumntype=true;
SELECT *
FROM udi.src_yx_dws_biz_item_status_f_di
WHERE ds = '20260406'
  AND shelf_status <> '下架'
  AND item_ipms_sku_code IN ('1012224')
  --AND shop_alias LIKE '%北京六十一店%'
  ;
  
set odps.sql.select.output.showcolumntype=true;
SELECT
    a.pos_store_id,
    a.store_code,
    a.dish_code,
    a.bom_relate_id,
    b.material_code,
    b.dish_unicode
FROM (
    SELECT pos_store_id, store_code, dish_code, bom_relate_id
    FROM argo_2.dwd_bom_relate_view_df
    WHERE ds = '2026032411'
) a
JOIN (
    SELECT bom_relate_id_b AS bom_relate_id, material_code, dish_unicode
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = '2026032411'
    GROUP BY bom_relate_id_b, material_code, dish_unicode
) b
ON a.bom_relate_id = b.bom_relate_id
WHERE b.material_code = '4059619'
    AND store_code = '108786';

-- 外卖链路排查  
--4

SELECT
    a.pos_store_id,
    a.store_code,
    a.material_code,
    a.dish_unicode AS map_dish_unicode,
    b.dish_unicode AS status_dish_unicode,
    b.is_sale,
    b.is_delete
FROM (
    SELECT 
        b.material_code,
        b.dish_unicode,
        a.pos_store_id,
        a.store_code
    FROM (
        SELECT pos_store_id,store_code,dish_code,bom_relate_id
        FROM argo_2.dwd_bom_relate_view_df
        WHERE ds ='2026040711'
    ) a
    JOIN (
        SELECT bom_relate_id_b AS bom_relate_id,material_code,dish_unicode
        FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
        WHERE ds = '2026040711'
        GROUP BY bom_relate_id_b,material_code,dish_unicode
    ) b
    ON a.bom_relate_id = b.bom_relate_id
    WHERE b.material_code = '3030245'
      AND a.pos_store_id = 'F91A83CFCC000000877400000014B030'
) a
LEFT JOIN (
    SELECT dish_unicode,is_sale,is_delete,pos_store_id
    FROM (
        SELECT dish_unicode,is_sale,is_delete,pos_store_id,
               ROW_NUMBER() OVER (PARTITION BY dish_unicode,pos_store_id ORDER BY ts DESC,IF(is_sale='Y',0,1),IF(is_delete='Y',1,0)) rn
        FROM cmdm.dim_itm_dish
        WHERE ds = '20260406'
        UNION
        SELECT dish_unicode,
               IF(eff_status='1','Y','N') AS is_sale,
               IF(state='1','N','Y') AS is_delete,
               shop_id AS pos_store_id,
               ROW_NUMBER() OVER (PARTITION BY dish_unicode,shop_id ORDER BY update_time DESC,IF(eff_status='1',0,1),IF(state='1',0,1)) rn
        FROM argo_2.ads_yc_store_dish_df
        WHERE ds = '20260407'
    ) t
    WHERE rn = 1
) b
ON a.dish_unicode = b.dish_unicode
AND a.pos_store_id = b.pos_store_id;

--3
SELECT
    a.pos_store_id,
    a.store_code,
    b.material_code,
    a.dish_code,
    b.dish_unicode,
    a.bom_relate_id
FROM (
    SELECT pos_store_id, store_code, dish_code, bom_relate_id
    FROM argo_2.dwd_bom_relate_view_df
    WHERE ds = '2026040711'
) a
JOIN (
    SELECT bom_relate_id_b AS bom_relate_id, material_code, dish_unicode
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = '2026040711'
    GROUP BY bom_relate_id_b, material_code, dish_unicode
) b
ON a.bom_relate_id = b.bom_relate_id
WHERE b.material_code = '3030245'
ORDER BY a.pos_store_id, b.dish_unicode;


--2
SELECT *
FROM argo_2.src_scm_material_configuration_item_df
WHERE ds = '2026040711'
  AND material_code = '3030245'
  --AND dr = 'N'
 -- AND config_type = 'LABEL'
 -- AND config_value = 'WASTAGE'
 ;

SELECT *
FROM argo_2.ads_algo_open_store_type_df
WHERE ds = '2026040711'
  AND material_code = '3030245';

SELECT a.*
FROM udi.ods_chain_scm_material_change_record_df a
WHERE a.ds = '20260406'
  AND a.material_code = '3030245'
  AND a.change_type IN ('ADD_ORDER_GOODS');


--1
SELECT *
FROM argo_2.dwd_dish_status_df
WHERE ds = '20260406'
  AND material_code = '3030245';


SELECT *
FROM udi.src_yx_dws_biz_item_status_f_di
WHERE ds = '20260406'
  AND shelf_status <> '下架'
  AND item_ipms_sku_code IN ('1021440','1021489','1021490','1021491','1021492','1021493')
  AND shop_alias LIKE '%北京六十五店%'
;

SELECT *
FROM argo_2.ads_algo_gyl_base_organization_day_df
WHERE ds = '2026040711'
  AND pos_store_id = 'F91A83CFCC000000877400000014B030';


SELECT *
FROM argo_2.src_takeaway_scm_pos_order_consume_di
WHERE ds = '20260406'
  AND dish_short_code IN ('1021440','1021489','1021490','1021491','1021492','1021493')
  AND shop_id = 'F91A83CFCC000000877400000014B030';

SELECT COUNT(*) AS cnt
FROM cmdm.dim_itm_dish
WHERE ds = '20260406'
  AND dish_unicode IS NULL;


SELECT *
FROM cmdm.dim_itm_dish
WHERE ds = '20260406'
  AND dish_code IN ('90010456','90010494','90010495','90010496','90010497','90010498')
  AND pos_store_id = 'F91A83CFCC000000877400000014B030';

SELECT *
FROM argo_2.ads_yc_store_dish_df
WHERE ds = MAX_PT('argo_2.ads_yc_store_dish_df')
  AND dish_unicode IN ('1021440','1021489','1021490','1021491','1021492','1021493')
  AND shop_id = 'F91A83CFCC000000877400000014B030';

SELECT
    a.pos_store_id,
    a.store_code,
    a.dish_code,
    a.bom_relate_id,
    b.material_code,
    b.dish_unicode
FROM (
    SELECT pos_store_id, store_code, dish_code, bom_relate_id
    FROM argo_2.dwd_bom_relate_view_df
    WHERE ds = '2026040711'
) a
JOIN (
    SELECT bom_relate_id_b AS bom_relate_id, material_code, dish_unicode
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
    WHERE ds = '2026040711'
    GROUP BY bom_relate_id_b, material_code, dish_unicode
) b
ON a.bom_relate_id = b.bom_relate_id
WHERE b.material_code = '3030245';

SELECT
  id,
  company_id,
  shop_id,
  dish_name,
  quick_code,
  dish_code,
  dish_short_code,
  introduction,
  dish_type_relate_id,
  print_out_type_id,
  is_remark,
  is_practice,
  is_taste,
  is_weigh,
  is_current_dish,
  enable_bi,
  unit,
  dish_type,
  combo_dish_price,
  combo_member_price,
  consumption_rate,
  image_path_big,
  image_path_middle,
  image_path_small,
  description,
  version,
  create_time,
  creator_id,
  modify_time,
  modifier_id,
  start_time,
  stop_time,
  qr_code,
  sort_no,
  remark,
  relate_id,
  dr,
  ts,
  weight,
  is_gift,
  is_discount,
  sale_manner,
  combo_for_psnnum,
  dish_out_type_id,
  fresh_time,
  is_cook,
  is_time_food,
  is_contain_pot,
  image_path_plane,
  i18n,
  display,
  dish_another_name,
  is_scan_order_show,
  is_show_top,
  print_sort_no,
  is_market_show,
  start_num,
  is_dine,
  is_takeout,
  is_takeaway,
  etl_flag,
  etl_date,
  etl_time,
  country,
  ds
 FROM argo_2.ods_jxc_pcm_pro_dish_df
 WHERE ds = '20260406' 
 LIMIT 1000
 ;



SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2.dwd_dish_status_df
 WHERE  ds = '20260404' 
 AND material_code = '3030245'
;
SELECT  
    store_code,
    material_code,
    json_data as dish_status,
    pos_store_id
    FROM argo_2.dwd_dish_data_aggregate_df a 
WHERE  ds='${today}' 
and EXISTS (select 1 from argo_2.dwd_jxc_store_material_base_df  c 
            where c.ds = '${todayhh}' and a.material_code = c.material_code and a.pos_store_id = c.pos_store_id)
AND material_code = '3030245'
;

SELECT
    bom,
    dish_status
FROM argo_2.dwd_strategy_inputdata_merge_hf
WHERE ds = '2026040711'
AND material_code = '3030245'
;

SELECT pos_store_id AS shop_id,material_code
    ,MAX(sap_code_new) AS sap_code_new
    ,rn
FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df_wastage_strategy')
AND material_code = '3030245'
GROUP BY pos_store_id,material_code,rn
;

SELECT shop_id,material_code
    ,MAX(top_table2) AS top_table2
    ,MAX(low_table2) AS low_table2
    ,MAX(re_top_table2) AS re_top_table2
    ,MAX(re_low_table2) AS re_low_table2
    ,MAX(calc_inventory) AS calc_inventory
    ,MAX(lg) AS lg
FROM argo_2.dwd_small_start_inventory_df
WHERE ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
AND material_code = '3030245'
GROUP BY shop_id,material_code
;



SELECT
  shopname,
  material_name,
  calc_log,
  ds
 FROM argo_2.ads_material_recommend_num_di
 WHERE ds = '20260406' 
 AND material_name LIKE '%云南酸汤冒菜汤%'
 LIMIT 1000;

SELECT
  shop_name,
  parent_category_name,
  material_name,
  out_sale,
  dish_status,
  ds
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026040711' 
 AND material_name LIKE '%云南酸汤冒菜汤%'
 LIMIT 1000;

SELECT
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  recommendnum,
  change_amount,
  sorting_inventory_last1,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  status,
  data_status,
  strategy_his_sales,
  real_calc_sell,
  recommendnum_1,
  recommendunit,
  wastage_type,
  ds
 FROM argo_2.ads_algo_material_recommend_check_df
 WHERE ds = '2026040711' 
 AND material_name LIKE '%云南酸汤冒菜汤%'
 LIMIT 1000;

SET odps.sql.type.system.odps2 = true;
SELECT
  pos_store_id,
  store_code,
  store_name,
  material_code,
  material_name,
  material_base_unit_name,
  parent_category_id,
  parent_category_name,
  avg_hight_dailysales,
  avg_low_dailysales,
  fc_list,
  ds
 FROM argo_2.dwd_strategy_inputdata_normal_remake_hf
 WHERE ds >= '2026032516' 
 AND ds <= '2026040316'
 AND store_name LIKE '厦门六店'
 --AND parent_category_name IN ('常温')
 AND material_name LIKE '%好煮易甄选拉面%'
 ;



SET odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS short_shelf_life_items_order_test (
    calc_date STRING COMMENT '计算日',
    store_code STRING COMMENT '门店编码',
    shop_id STRING COMMENT 'pos门店id',
    data_id STRING COMMENT '唯一主键',
    material_code STRING COMMENT '物料编码',

    parent_category_id STRING COMMENT '一级分类编码',
    category_id STRING COMMENT '二级分类编码',
    spec_proportion STRING COMMENT '开货规格',

    recommendnum DOUBLE COMMENT 'T日推荐开货数量',
    yy_recommend DOUBLE COMMENT '运营推荐订货量',
    forecast_today DOUBLE COMMENT '算法今日预测',

    calc_date_real_order_label DOUBLE COMMENT '实际下单量(label)',
    material_base_unit_code STRING COMMENT '基本单位编码',
    material_base_unit_name STRING COMMENT '基本单位'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='短保品计算偏差率数据');





WITH materialSale as (
    SELECT
  pos_store_id,
  store_code,
  store_name,
  material_code,
  material_sale,
  new_material_flag,
  new_material_json
 FROM argo_2.dwd_jxc_store_material_sale_data_df
 WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_sale_data_df')
)
SELECT
    pos_store_id,
    material_code,
    COUNT(*) AS cnt
FROM materialSale
GROUP BY pos_store_id, material_code
HAVING COUNT(*) > 1;

WITH fc_list AS (
    SELECT 
        pos_store_id,
        material_code,
        fc_list  
    FROM argo_2.ads_forecast_data_fusion_std_fix_df 
    WHERE ds = MAX_PT('argo_2.ads_forecast_data_fusion_std_fix_df')
)
SELECT
    pos_store_id,
    material_code,
    COUNT(*) AS cnt
FROM fc_list
GROUP BY pos_store_id, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC;


WITH receive as (
    select pos_store_id,store_name,material_code,receive,sell,recommend_list,sale_out_list,inventory,material_unit as material_unit_x,
        trans_inventory,out_sale,residue
    from argo_2.dwd_jxc_sale_stock_change_base_hf
    where ds= MAX_PT('argo_2.dwd_jxc_sale_stock_change_base_hf')
)
SELECT
    pos_store_id,
    material_code,
    COUNT(*) AS cnt
FROM receive
GROUP BY pos_store_id, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC;

WITH frozenlogic as (
SELECT
  shopid,
  material_code,
  store_code,
  today_refer_order_sum,
  recommendnum,
  hecha_group,
  ds
 FROM argo_2.ads_frozen_under_logic_order_df
 WHERE ds = MAX_PT('argo_2.ads_frozen_under_logic_order_df') 
)
,
daydiff1 as (
    SELECT
  shop_id,
  store_code,
  material_code,
  day_diff,
  --onthewaynum
  IF(parent_category_name IN ('火锅底料','常温','冷冻'),onthewaynum,'0') AS onthewaynum
 FROM argo_2.dws_chain_algo_next_frequency_forecast_df
 WHERE ds = MAX_PT('argo_2.dws_chain_algo_next_frequency_forecast_df')
)
SELECT
    store_code,
    material_code,
    COUNT(*) AS cnt
FROM frozenlogic
GROUP BY store_code, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC;


WITH ikms as (
    SELECT 
        shop_code AS store_code,
        material_code,
        busi_date,
        CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather LIKE '%雨%' THEN rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather NOT LIKE '%雨%' THEN n_rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather LIKE '%雨%' THEN rain_5_7
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather NOT LIKE '%雨%' THEN n_rain_5_7
            ELSE 0
        END AS qty_add,
        CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) THEN week1_4_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4) THEN week_5_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (5) THEN week_6_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (6) THEN week_7_ratio
            ELSE 0
        END AS up_ratio,
        moq
    FROM 
        (
            SELECT 
                shop_code,standard_code,rain_1_4,rain_5_7,n_rain_1_4,n_rain_5_7,
                TO_CHAR(DATEADD(GETDATE(),2,'dd'),'yyyymmdd') AS busi_date,
                week1_4_ratio,week_5_ratio,week_6_ratio,week_7_ratio,moq,material_code
            FROM udi.src_ikms_takeaway_forecast_df
            WHERE ds = MAX_PT ('udi.src_ikms_takeaway_forecast_df')
        ) a 
    LEFT JOIN 
        (
            SELECT area,daytime,day_weather
            FROM alg_prd.ods_future_weather_info_di
            WHERE ds = MAX_PT ('alg_prd.ods_future_weather_info_di')
              AND area = '海淀'
        ) b
    ON a.busi_date = b.daytime
)
SELECT
    store_code,
    material_code,
    COUNT(*) AS cnt
FROM ikms
GROUP BY store_code, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC;


SELECT
    shop_id,
    material_code,
    COUNT(*) AS cnt
FROM argo_2.dws_chain_algo_next_frequency_forecast_df
WHERE ds = MAX_PT('argo_2.dws_chain_algo_next_frequency_forecast_df')
GROUP BY shop_id, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC
LIMIT 100;


SELECT
    pos_store_id,
    material_code,
    COUNT(*) AS cnt
FROM argo_2.dws_algo_day_diff_df
WHERE ds = MAX_PT('argo_2.dws_algo_day_diff_df')
GROUP BY pos_store_id, material_code
HAVING COUNT(*) > 1
ORDER BY cnt DESC
LIMIT 100;

SELECT 
    pos_store_id,
    material_code,
    COUNT(*) as cnt
FROM argo_2.dwd_strategy_inputdata_normal_remake_hf

--FROM argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf

--FROM argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf
WHERE ds = '2026040214'
GROUP BY pos_store_id, material_code
HAVING cnt > 1;

SELECT 
    pos_store_id,
    material_code,
    COUNT(*) as cnt
FROM argo_2.dwd_strategy_inputdata_normal_remake_hf
WHERE ds = '2026040214'
GROUP BY pos_store_id, material_code
HAVING cnt > 1;

SELECT
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  recommendnum,
  material_base_unit_code,
  material_base_unit_name,
  version,
  predict_order,
  ds
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026040211'
 AND parent_category_name IN ('果蔬', '保鲜');

SELECT 
    --shop_name,
    store_name,
    parent_category_name, material_code, material_name, material_base_unit_code,
        material_base_unit_name
        --COUNT(*) AS null_count
        --predict_order
FROM argo_2.dwd_strategy_inputdata_merge_hf
WHERE ds = '2026040210'
  AND parent_category_name IN ('果蔬', '保鲜')
  --AND material_code in ('4059449','4771660')
  AND material_code in ('4016895','4054535','4054537')
  --AND store_name like '%重庆%'
  --AND predict_order IS NOT NULL
  --AND is_open_gyl = '否'
  AND shop_name IN ('上海五店');
  --AND material_base_unit_code IS NULL;

SELECT store_name,parent_category_name, recommendnum, material_code, material_name, material_base_unit_code,
        material_base_unit_name, is_short_sku,is_open_gyl
        --COUNT(*) AS null_count
        --predict_order
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds = '2026040210'
  AND parent_category_name IN ('果蔬', '保鲜')
  --AND material_code in ('4059449','4771660')
  AND material_code in ('4016895','4054535','4054537')
  --AND store_name like '%重庆%'
  --AND predict_order IS NOT NULL
  --AND is_open_gyl = '否'
  AND store_name IN ('上海五店');
  --AND material_base_unit_code IS NULL;

SELECT store_name,parent_category_name, recommendnum, material_code, material_name, material_base_unit_code,material_base_unit_name,
        is_short_sku,is_open_gyl,
        --COUNT(*) AS null_count
        predict_order
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds = '2026040211'
  AND parent_category_name IN ('果蔬', '保鲜')
  AND predict_order IS NULL
  AND material_base_unit_code IS NOT NULL;
--GROUP BY parent_category_name,recommendnum,material_base_unit_code;

SELECT parent_category_name, COUNT(*) AS total_count
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds = '2026040211'
  AND parent_category_name IN ('果蔬', '保鲜')
GROUP BY parent_category_name;



ALTER TABLE argo_2_dev.dwd_algo_material_recommend_check_df 
ADD COLUMNS (
    predict_order DOUBLE COMMENT '短保品预测订货量'
);

ALTER TABLE argo_2.dwd_algo_material_recommend_check_df 
ADD COLUMNS (
    predict_order DOUBLE COMMENT '短保品预测订货量'
);

ALTER TABLE argo_2_dev.ads_algo_material_recommend_check_df 
ADD COLUMNS (
    predict_order DOUBLE COMMENT '短保品预测订货量'
);

ALTER TABLE argo_2.ads_algo_material_recommend_check_df 
ADD COLUMNS (
    predict_order DOUBLE COMMENT '短保品预测订货量'
);



SELECT shopid, material_code, COUNT(*)
FROM argo_2.dwd_short_shelf_items_order_hurdle_model_di
WHERE ds = MAX_PT('argo_2.dwd_short_shelf_items_order_hurdle_model_di')
GROUP BY shopid, material_code
HAVING COUNT(*) > 1;

--DROP TABLE IF EXISTS argo_2.ads_algo_short_shelf_life_items_order_df;

