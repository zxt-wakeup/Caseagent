--odps sql 
--********************************************************************--
--创建时间:2026-04-23 09:58:25
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS ads_auto_beef_order_plan_di (
--     store_code                  STRING COMMENT '门店编码',
--     store_name                  STRING COMMENT '门店名称',
--     pos_store_id                STRING COMMENT 'POS门店ID',
--     customer_code               STRING COMMENT '客户编码',

--     biz_date                    STRING COMMENT '业务日期',
--     order_mode                  STRING COMMENT '订货模式',

--     material_code               STRING COMMENT '物料编码',
--     material_name               STRING COMMENT '物料名称',

--     part_group                  STRING COMMENT '部位大类',
--     part_code                   STRING COMMENT '部位编码',
--     source_code                 STRING COMMENT '来源编码',

--     strategy_kg                 DOUBLE COMMENT '策略计算重量kg',
--     final_order_kg              DOUBLE COMMENT '最终订货重量kg',
--     final_order_open_unit       DOUBLE COMMENT '最终开货单位',

--     scheme_code                 STRING COMMENT '方案编码',
--     scheme_name                 STRING COMMENT '方案名称',

--     scheme_deviation_kg         DOUBLE COMMENT '方案偏差重量kg',
--     scheme_tender_kg            DOUBLE COMMENT '嫩肉方案重量kg',
--     scheme_dragon_kg            DOUBLE COMMENT '吊龙方案重量kg',
--     scheme_fat_kg               DOUBLE COMMENT '肥胼方案重量kg',

--     tender_strategy_kg          DOUBLE COMMENT '嫩肉策略重量kg',
--     dragon_strategy_kg          DOUBLE COMMENT '吊龙策略重量kg',
--     fat_strategy_kg             DOUBLE COMMENT '肥胼策略重量kg',

--     sellout_risk_score          DOUBLE COMMENT '沽清风险分',

--     peak_day_type               STRING COMMENT '峰型类型',

--     material_base_unit_code     STRING COMMENT '基本单位编码',
--     material_base_unit_name     STRING COMMENT '基本单位名称',

--     order_unit_code             STRING COMMENT '订货单位编码',
--     order_unit_name             STRING COMMENT '订货单位名称',

--     rule_version                STRING COMMENT '规则版本',

--     etl_time                    DATETIME COMMENT 'ETL时间'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='鲜切肉智能订货结果明细表')
-- ;


INSERT OVERWRITE TABLE argo_2.ads_auto_beef_order_plan_di PARTITION (ds='${bizdate}')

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
-- /*
-- target_store AS (
--     -- 原飞书试点门店范围暂时停用；当前由 dwd_jxc_store_material_base_df 的门店+物料配置驱动。
--     SELECT DISTINCT
--         TRIM(store_name) AS store_name
--     FROM argo_2.src_feishu_argo_mid_store_df
--     WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
--       AND flag = '是'
--       AND store_name IS NOT NULL
--       AND store_name LIKE '%北京%'

--     UNION

--     SELECT DISTINCT
--         TRIM(store_name) AS store_name
--     FROM argo_2.src_feishu_argo_mid_store_df
--     WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
--       AND flag = '是'
--       AND store_name IS NOT NULL
--       AND store_name LIKE '%天津%'
-- ),
-- */
rule_active_raw AS (
    -- Stage1输出：门店-菜品规格-真实牛肉物料-BOM单份消耗量
    SELECT
        store_code,
        pos_store_id,
        customer_code,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        material_code,
        material_name,
        material_alias,
        part_group,
        -- part_group AS part_class, -- 当前Stage1仅保留main/other，且后续未使用，暂时注释
        part_code,
        CAST(ratio AS DOUBLE) AS ratio,
        CAST(ratio_sum AS DOUBLE) AS ratio_sum,
        dish_code,
        dish_unicode,
        dish_name,
        CAST(serving_weight_kg AS DOUBLE) AS serving_weight_kg,
        CAST(loss_rate AS DOUBLE) AS loss_rate,
        rule_version
    FROM argo_2.ads_auto_beef_dish_part_rule_di
    WHERE ds = '${bizdate}'
      AND serving_weight_kg IS NOT NULL
      AND material_code IS NOT NULL
),
rule_active AS (
    -- 相同门店、dish_unicode、物料视为同一条菜品物料规则；
    -- dish_name、dish_code及其他描述字段取MAX，避免维表多名称导致需求重复计算。
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(customer_code) AS customer_code,
        MAX(order_mode) AS order_mode,
        combination_material_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        material_code,
        MAX(material_name) AS material_name,
        MAX(material_alias) AS material_alias,
        MAX(part_group) AS part_group,
        MAX(part_code) AS part_code,
        MAX(ratio) AS ratio,
        MAX(ratio_sum) AS ratio_sum,
        MAX(dish_code) AS dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,
        MAX(serving_weight_kg) AS serving_weight_kg,
        MAX(loss_rate) AS loss_rate,
        MAX(rule_version) AS rule_version
    FROM rule_active_raw
    GROUP BY
        pos_store_id,
        combination_material_code,
        material_code,
        dish_unicode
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
-- rule_part_class_scope AS (
--     -- 原逻辑用于区分explicit/substitute/other；当前Stage1仅保留main/other，且下游未引用，暂时注释
--     SELECT DISTINCT
--         pos_store_id,
--         dish_unicode,
--         part_class
--     FROM rule_active
-- ),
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
    --WHERE f.pos_store_id <> 'C133532EFC000000A60000000016E000'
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
    -- 当日估算少卖量最高不超过实际观察销量的 60%，对于全天沽清但实际销量为 0 的菜品，不承担少卖损失量，仅作为 sellout 标记参与风险识别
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
material_priority_base AS (
    -- 物料优先级：priority数值越大，优先级越高。
    -- 同一门店、菜品、物料若存在多条记录，保留最高priority；rn仅作为同优先级时的辅助顺序。
    SELECT
        pos_store_id,
        dish_unicode,
        material_code,
        MAX(store_code) AS store_code,
        MAX(dish_code) AS dish_code,
        MAX(material_name) AS material_name,
        MAX(CAST(priority AS DOUBLE)) AS material_priority,
        MIN(CAST(NVL(rn, 999999) AS BIGINT)) AS source_rn,
        MAX(recommend_flag_new) AS recommend_flag_new
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df')
      AND pos_store_id IS NOT NULL
      AND dish_unicode IS NOT NULL
      AND material_code IS NOT NULL
      AND priority IS NOT NULL
    GROUP BY
        pos_store_id,
        dish_unicode,
        material_code
),
combination_detail_config AS (
    -- 门店组合结构完全从Stage1读取，不写死父物料、明细物料编码或明细数量。
    SELECT
        pos_store_id,
        combination_material_code,
        material_code,
        MAX(material_name) AS material_name,
        MAX(material_alias) AS material_alias,
        MAX(part_group) AS part_group,
        MAX(part_code) AS part_code,
        MAX(CAST(ratio AS DOUBLE)) AS ratio,
        MAX(CAST(ratio_sum AS DOUBLE)) AS ratio_sum,
        MAX(CAST(loss_rate AS DOUBLE)) AS loss_rate,
        MAX(rule_version) AS rule_version
    FROM rule_active
    WHERE combination_material_code IS NOT NULL
      AND material_code <> combination_material_code
      AND NVL(CAST(ratio AS DOUBLE), 0) > 0
      AND NVL(CAST(ratio_sum AS DOUBLE), 0) > 0
    GROUP BY
        pos_store_id,
        combination_material_code,
        material_code
),
direct_dish_material_candidate AS (
    -- Stage1中实际存在的菜品-物料候选。
    SELECT
        store_code,
        pos_store_id,
        customer_code,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        material_code,
        material_name,
        material_alias,
        part_group,
        part_code,
        ratio,
        ratio_sum,
        dish_code,
        dish_unicode,
        dish_name,
        serving_weight_kg,
        loss_rate,
        rule_version,
        CASE
            WHEN combination_material_code IS NOT NULL
             AND material_code = combination_material_code
            THEN 1 ELSE 0
        END AS is_combination_parent
    FROM rule_active
),
combination_parent_candidate AS (
    -- 为每个配置了组合物料的门店菜品动态补充组合父物料候选。
    -- 不写死1000538；父物料编码直接取Stage1的combination_material_code。
    -- serving_weight取同一菜品候选规则中的MAX，表示该菜品单份总牛肉用量。
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(customer_code) AS customer_code,
        MAX(order_mode) AS order_mode,
        combination_material_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        combination_material_code AS material_code,
        MAX(combination_material_alias) AS material_name,
        MAX(combination_material_alias) AS material_alias,
        'combination_parent' AS part_group,
        MAX(combination_material_code) AS part_code,
        CAST(NULL AS DOUBLE) AS ratio,
        MAX(ratio_sum) AS ratio_sum,
        MAX(dish_code) AS dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,
        MAX(serving_weight_kg) AS serving_weight_kg,
        MAX(loss_rate) AS loss_rate,
        MAX(rule_version) AS rule_version,
        CAST(1 AS BIGINT) AS is_combination_parent
    FROM rule_active
    WHERE combination_material_code IS NOT NULL
    GROUP BY
        pos_store_id,
        combination_material_code,
        dish_unicode
),
dish_material_candidate_union AS (
    SELECT * FROM direct_dish_material_candidate
    UNION ALL
    SELECT * FROM combination_parent_candidate
),
dish_material_candidate AS (
    -- 对直接候选与动态补充的父物料候选收敛去重。
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(customer_code) AS customer_code,
        MAX(order_mode) AS order_mode,
        combination_material_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        material_code,
        MAX(material_name) AS material_name,
        MAX(material_alias) AS material_alias,
        MAX(part_group) AS part_group,
        MAX(part_code) AS part_code,
        MAX(ratio) AS ratio,
        MAX(ratio_sum) AS ratio_sum,
        MAX(dish_code) AS dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,
        MAX(serving_weight_kg) AS serving_weight_kg,
        MAX(loss_rate) AS loss_rate,
        MAX(rule_version) AS rule_version,
        MAX(is_combination_parent) AS is_combination_parent
    FROM dish_material_candidate_union
    GROUP BY
        pos_store_id,
        combination_material_code,
        material_code,
        dish_unicode
),
forecast_material_candidate AS (
    -- 先关联门店已配置候选，再关联优先级。
    -- 未配置的物料不会进入候选；同一菜品可以同时拥有组合父物料和独立物料候选。
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        f.dish_unicode,
        f.week_day,
        f.forecast_qty_raw,
        f.forecast_qty_corr,
        f.sellout_risk_score,
        f.sellout_uplift_qty,
        r.customer_code,
        r.order_mode,
        r.combination_material_code,
        r.combination_material_alias,
        r.combination_base_unit,
        r.material_code,
        r.material_name,
        r.material_alias,
        r.part_group,
        r.part_code,
        r.ratio,
        r.ratio_sum,
        r.dish_code,
        r.dish_name,
        r.serving_weight_kg,
        r.loss_rate,
        r.rule_version,
        r.is_combination_parent,
        p.material_priority,
        p.source_rn
    FROM forecast_dish_corr f
    JOIN dish_material_candidate r
      ON f.pos_store_id = r.pos_store_id
     AND f.dish_unicode = r.dish_unicode
    LEFT JOIN material_priority_base p
      ON r.pos_store_id = p.pos_store_id
     AND r.dish_unicode = p.dish_unicode
     AND r.material_code = p.material_code
),
forecast_material_candidate_ranked AS (
    -- priority数值越大越优先。
    -- 同一菜品允许保留多个并列最高优先级物料：
    -- 1）单物料菜通常只有一个最高优先级物料；
    -- 2）三拼、四拼等组合菜可以有多个组成物料同为最高优先级，需全部保留并分别按各自BOM重量计算；
    -- 3）组合父物料菜若父物料优先级最高，则只保留父物料，后续再按Stage1 ratio拆分。
    SELECT
        a.*,
        MAX(NVL(a.material_priority, 0)) OVER (
            PARTITION BY
                a.pos_store_id,
                a.biz_date,
                a.dish_unicode
        ) AS max_material_priority
    FROM forecast_material_candidate a
),
selected_forecast_material AS (
    -- 保留该门店、日期、菜品下所有并列最高优先级候选，
    -- 不再使用ROW_NUMBER强制只选一个物料，避免三拼/四拼只落到单一部位。
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        dish_unicode,
        week_day,
        forecast_qty_raw,
        forecast_qty_corr,
        sellout_risk_score,
        sellout_uplift_qty,
        customer_code,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        material_code,
        material_name,
        material_alias,
        part_group,
        part_code,
        ratio,
        ratio_sum,
        dish_code,
        dish_name,
        serving_weight_kg,
        loss_rate,
        rule_version,
        is_combination_parent,
        material_priority,
        source_rn,
        max_material_priority
    FROM forecast_material_candidate_ranked
    WHERE NVL(material_priority, 0) = max_material_priority
),
direct_material_demand_raw AS (
    -- 优先级最终选中普通明细/独立物料时，直接计算到该物料。
    SELECT
        f.store_code,
        f.pos_store_id,
        f.customer_code,
        f.biz_date,
        f.order_mode,
        f.combination_material_code,
        f.combination_material_alias,
        f.combination_base_unit,
        f.material_code,
        f.material_name,
        f.material_alias,
        f.part_group,
        f.part_code,
        f.ratio,
        f.ratio_sum,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        f.forecast_qty_raw,
        f.forecast_qty_corr,
        f.sellout_risk_score,
        f.sellout_uplift_qty,
        f.serving_weight_kg,
        f.loss_rate,
        ROUND(
            f.forecast_qty_raw * f.serving_weight_kg
            / GREATEST(1.0 - NVL(f.loss_rate, 0), 0.01)
        , 6) AS raw_demand_kg,
        ROUND(
            f.forecast_qty_corr * f.serving_weight_kg
            / GREATEST(1.0 - NVL(f.loss_rate, 0), 0.01)
        , 6) AS corr_demand_kg,
        f.rule_version
    FROM selected_forecast_material f
    WHERE NVL(f.is_combination_parent, 0) = 0
),
combination_parent_dish_demand AS (
    -- 优先级最终选中组合父物料时，仅在父物料层计算一次总需求。
    SELECT
        store_code,
        pos_store_id,
        customer_code,
        biz_date,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        dish_code,
        dish_unicode,
        dish_name,
        forecast_qty_raw,
        forecast_qty_corr,
        sellout_risk_score,
        sellout_uplift_qty,
        serving_weight_kg,
        NVL(loss_rate, 0.05) AS parent_loss_rate,
        ROUND(
            forecast_qty_raw * serving_weight_kg
            / GREATEST(1.0 - NVL(loss_rate, 0.05), 0.01)
        , 6) AS parent_raw_demand_kg,
        ROUND(
            forecast_qty_corr * serving_weight_kg
            / GREATEST(1.0 - NVL(loss_rate, 0.05), 0.01)
        , 6) AS parent_corr_demand_kg,
        rule_version
    FROM selected_forecast_material
    WHERE NVL(is_combination_parent, 0) = 1
),
combination_parent_demand_allocated AS (
    -- 组合父物料需求按Stage1动态ratio拆到当前全部组合明细物料。
    SELECT
        p.store_code,
        p.pos_store_id,
        p.customer_code,
        p.biz_date,
        p.order_mode,
        p.combination_material_code,
        p.combination_material_alias,
        p.combination_base_unit,
        c.material_code,
        c.material_name,
        c.material_alias,
        c.part_group,
        c.part_code,
        c.ratio,
        c.ratio_sum,
        p.dish_code,
        p.dish_unicode,
        p.dish_name,
        p.forecast_qty_raw,
        p.forecast_qty_corr,
        p.sellout_risk_score,
        p.sellout_uplift_qty,
        ROUND(p.serving_weight_kg * c.ratio / c.ratio_sum, 6) AS serving_weight_kg,
        NVL(c.loss_rate, p.parent_loss_rate) AS loss_rate,
        ROUND(p.parent_raw_demand_kg * c.ratio / c.ratio_sum, 6) AS raw_demand_kg,
        ROUND(p.parent_corr_demand_kg * c.ratio / c.ratio_sum, 6) AS corr_demand_kg,
        COALESCE(c.rule_version, p.rule_version) AS rule_version
    FROM combination_parent_dish_demand p
    JOIN combination_detail_config c
      ON p.pos_store_id = c.pos_store_id
     AND p.combination_material_code = c.combination_material_code
    WHERE NVL(c.ratio, 0) > 0
      AND NVL(c.ratio_sum, 0) > 0
),
material_demand_raw AS (
    SELECT * FROM direct_material_demand_raw
    UNION ALL
    SELECT * FROM combination_parent_demand_allocated
),
beef_material_agg AS (
    -- 门店+日期+真实物料级预测；组合模式下三个主部位仍先独立计算
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(customer_code) AS customer_code,
        biz_date,
        MAX(order_mode) AS order_mode,
        MAX(combination_material_code) AS combination_material_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        material_code,
        MAX(material_name) AS material_name,
        MAX(material_alias) AS material_alias,
        MAX(part_group) AS part_group,
        MAX(part_code) AS part_code,
        MAX(ratio) AS ratio,
        MAX(ratio_sum) AS ratio_sum,
        SUM(forecast_qty_raw) AS forecast_qty_raw,
        SUM(forecast_qty_corr) AS forecast_qty_corr,
        SUM(sellout_uplift_qty) AS sellout_uplift_qty,
        SUM(raw_demand_kg) AS raw_demand_kg,
        SUM(corr_demand_kg) AS corr_demand_kg,
        ROUND(
            CASE
                WHEN SUM(forecast_qty_raw) <= 0 THEN 1.0
                WHEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw) > 1.0
                THEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw)
                ELSE 1.0
            END
        , 6) AS sellout_factor,
        ROUND(AVG(sellout_risk_score), 6) AS sellout_risk_score,
        MAX(rule_version) AS rule_version
    FROM material_demand_raw
    GROUP BY pos_store_id, biz_date, material_code
),
rule_order_store_material AS (
    -- Stage1规则推导出的理论订货对象范围：组合模式取组合父物料，独立/other取自身物料。
    SELECT DISTINCT
        pos_store_id,
        CAST(combination_material_code AS STRING) AS material_code
    FROM rule_active
    WHERE combination_material_code IS NOT NULL

    UNION

    SELECT DISTINCT
        pos_store_id,
        CAST(material_code AS STRING) AS material_code
    FROM rule_active
    WHERE material_code IS NOT NULL
      AND (
            order_mode = 'independent'
         OR part_group = 'other'
      )
),
store_material AS (
    -- 最终门店+物料配置范围；替代原 target_store 门店清单，并为最终结果补充主数据属性。
    SELECT
        pos_store_id,
        store_code,
        store_name,
        customer_code,
        material_code,
        material_name
    FROM (
        SELECT
            CAST(pos_store_id AS STRING) AS pos_store_id,
            CAST(store_code AS STRING) AS store_code,
            TRIM(store_name) AS store_name,
            CAST(customer_code AS STRING) AS customer_code,
            CAST(material_code AS STRING) AS material_code,
            material_name,
            ROW_NUMBER() OVER (
                PARTITION BY CAST(pos_store_id AS STRING), CAST(material_code AS STRING)
                ORDER BY CAST(store_code AS STRING), CAST(customer_code AS STRING)
            ) AS rn
        FROM argo_2.dwd_jxc_store_material_base_df
        --WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
        WHERE ds = 2026071816
          AND pos_store_id IS NOT NULL
          AND material_code IS NOT NULL
    ) t
    WHERE rn = 1
),
store_scope AS (
    -- dwd_jxc_store_material_base_df 只负责确认参与计算的门店范围。
    -- 物料范围仍由 Stage1 规则动态推导，避免组合父物料尚未在进销存表单独配置时被误过滤。
    SELECT DISTINCT
        pos_store_id
    FROM store_material
),
store_master AS (
    -- 门店基础属性按门店粒度汇总；组合父物料未在 store_material 中单独配置时仍可补齐门店信息。
    SELECT
        pos_store_id,
        MAX(store_code) AS store_code,
        MAX(store_name) AS store_name,
        MAX(customer_code) AS customer_code
    FROM store_material
    GROUP BY pos_store_id
),
effective_store_material AS (
    -- 有效订货物料范围：Stage1 决定物料，进销存基础表只限制门店。
    SELECT DISTINCT
        r.pos_store_id,
        r.material_code
    FROM rule_order_store_material r
    JOIN store_scope s
      ON r.pos_store_id = s.pos_store_id
),
forecast_order_material_map AS (
    -- 将 dwd_forecast_dish_sale_data_df 的来源物料映射到最终订货对象。
    -- 组合模式：父物料自身预测及 ratio>0 的 main 明细均汇总到组合父物料；
    -- 独立模式及 other：保留自身物料编码。
    SELECT DISTINCT
        r.pos_store_id,
        CAST(r.combination_material_code AS STRING) AS source_material_code,
        CAST(r.combination_material_code AS STRING) AS order_material_code
    FROM rule_active r
    JOIN store_scope s
      ON r.pos_store_id = s.pos_store_id
    WHERE r.order_mode = 'combination'
      AND r.combination_material_code IS NOT NULL

    UNION

    SELECT DISTINCT
        r.pos_store_id,
        CAST(r.material_code AS STRING) AS source_material_code,
        CAST(r.combination_material_code AS STRING) AS order_material_code
    FROM rule_active r
    JOIN store_scope s
      ON r.pos_store_id = s.pos_store_id
    WHERE r.order_mode = 'combination'
      AND r.combination_material_code IS NOT NULL
      AND r.part_group = 'main'
      AND NVL(CAST(r.ratio AS DOUBLE), 0) > 0

    UNION

    SELECT DISTINCT
        r.pos_store_id,
        CAST(r.material_code AS STRING) AS source_material_code,
        CAST(r.material_code AS STRING) AS order_material_code
    FROM rule_active r
    JOIN store_scope s
      ON r.pos_store_id = s.pos_store_id
    WHERE r.material_code IS NOT NULL
      AND (
            r.order_mode = 'independent'
         OR r.part_group = 'other'
      )
),
beef_total_cap AS (
    -- 恢复后的 total_cap 按最终订货对象汇总。
    -- 组合父物料 = 父物料自身预测 + 组合 main 明细预测；独立/other = 自身预测。
    SELECT
        CAST(a.pos_store_id AS STRING) AS pos_store_id,
        a.biz_date,
        m.order_material_code AS material_code,
        MAX(a.material_base_unit_code) AS material_base_unit_code,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df a
    JOIN forecast_order_material_map m
      ON CAST(a.pos_store_id AS STRING) = m.pos_store_id
     AND CAST(a.material_code AS STRING) = m.source_material_code
    WHERE a.ds = '${bizdate}'
      AND a.`type` = 'dish'
      AND a.biz_date > '${bizdate}'
      AND a.biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    GROUP BY
        CAST(a.pos_store_id AS STRING),
        a.biz_date,
        m.order_material_code
),
inventory_flow_sales_raw_50d AS (
    -- 近50天库存流水销售出库明细，用物料流水直接构建牛肉物料级历史锚点
    SELECT
        CAST(a.shop_id AS STRING) AS pos_store_id,
        a.shop_name AS store_name,
        CAST(a.material_code AS STRING) AS material_code,
        IF(
            CAST(SUBSTR(CAST(a.change_time AS STRING), 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')
        ) AS biz_date,
        NVL(a.change_amount, 0) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    JOIN effective_store_material s
      ON CAST(a.shop_id AS STRING) = s.pos_store_id
     AND CAST(a.material_code AS STRING) = s.material_code
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_type = 'REDUCE_SALE'
),
inventory_flow_sales_50d AS (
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
inventory_flow_sales_tagged_50d AS (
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
    WHERE s.inventory_flow_sale_kg > 0
),
inventory_flow_robust_stat_50d AS (
    -- 近50天库存流水中位数/最大值：用于最终历史动态上限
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
    GROUP BY
        pos_store_id,
        material_code
),
hist_total_cap AS (
    -- 历史 total_cap 使用与未来一致的“来源物料 -> 最终订货对象”映射，
    -- 保证组合父物料库存流水与父物料+main明细的历史预测总量口径一致。
    SELECT
        CAST(a.pos_store_id AS STRING) AS pos_store_id,
        a.biz_date,
        m.order_material_code AS material_code,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS hist_total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df a
    JOIN forecast_order_material_map m
      ON CAST(a.pos_store_id AS STRING) = m.pos_store_id
     AND CAST(a.material_code AS STRING) = m.source_material_code
    WHERE a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -16, 'dd'), 'yyyymmdd')
      AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
      AND a.`type` = 'dish'
      AND a.biz_date = TO_CHAR(DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 2, 'dd'), 'yyyymmdd')
      AND a.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND a.biz_date < '${bizdate}'
    GROUP BY
        CAST(a.pos_store_id AS STRING),
        a.biz_date,
        m.order_material_code
),
inventory_flow_hist_base AS (
    -- 近14天库存流水销售出库与历史预测总量对齐，计算物料级偏差因子
    SELECT
        s.pos_store_id,
        s.material_code,
        s.biz_date,
        s.inventory_flow_sale_kg AS stock_flow_sale_kg,
        h.hist_total_cap_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM inventory_flow_sales_50d s
    LEFT JOIN hist_total_cap h
      ON s.pos_store_id = h.pos_store_id
     AND s.material_code = h.material_code
     AND s.biz_date = h.biz_date
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
    WHERE s.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND s.biz_date < '${bizdate}'
      AND s.inventory_flow_sale_kg > 0
      AND NVL(h.hist_total_cap_kg, 0) > 0
),
inventory_flow_bias_avg AS (
    -- 近14天库存流水用于偏差因子和均值；近50天库存流水用于稳健中位数/最大值
    SELECT
        a.pos_store_id,
        a.material_code,
        a.high_peak_bias_factor_raw,
        a.low_peak_bias_factor_raw,
        a.high_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_median_50d_kg
            ELSE a.high_peak_stock_flow_median_14d_kg
        END AS high_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_max_50d_kg
            ELSE a.high_peak_stock_flow_max_14d_kg
        END AS high_peak_stock_flow_max_kg,

        a.low_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_median_50d_kg
            ELSE a.low_peak_stock_flow_median_14d_kg
        END AS low_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_max_50d_kg
            ELSE a.low_peak_stock_flow_max_14d_kg
        END AS low_peak_stock_flow_max_kg,

        a.high_peak_sample_days,
        a.low_peak_sample_days,
        NVL(r.high_peak_50d_sample_days, 0) AS high_peak_50d_sample_days,
        NVL(r.low_peak_50d_sample_days, 0) AS low_peak_50d_sample_days,

        a.high_peak_stock_flow_sum_kg,
        a.high_peak_hist_pred_sum_kg,
        a.low_peak_stock_flow_sum_kg,
        a.low_peak_hist_pred_sum_kg
    FROM (
        SELECT
            pos_store_id,
            material_code,

            CASE
                WHEN SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
                ELSE SUM(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg ELSE 0 END)
                     / SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END)
            END AS high_peak_bias_factor_raw,

            CASE
                WHEN SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
                ELSE SUM(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg ELSE 0 END)
                     / SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END)
            END AS low_peak_bias_factor_raw,

            AVG(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END) AS high_peak_stock_flow_avg_kg,
            PERCENTILE_APPROX(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END, 0.5) AS high_peak_stock_flow_median_14d_kg,
            MAX(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END) AS high_peak_stock_flow_max_14d_kg,

            AVG(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END) AS low_peak_stock_flow_avg_kg,
            PERCENTILE_APPROX(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END, 0.5) AS low_peak_stock_flow_median_14d_kg,
            MAX(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END) AS low_peak_stock_flow_max_14d_kg,

            COUNT(DISTINCT CASE WHEN day_type = 'peak' THEN biz_date END) AS high_peak_sample_days,
            COUNT(DISTINCT CASE WHEN day_type = 'normal' THEN biz_date END) AS low_peak_sample_days,

            SUM(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg ELSE 0 END) AS high_peak_stock_flow_sum_kg,
            SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) AS high_peak_hist_pred_sum_kg,
            SUM(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg ELSE 0 END) AS low_peak_stock_flow_sum_kg,
            SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) AS low_peak_hist_pred_sum_kg
        FROM inventory_flow_hist_base
        GROUP BY
            pos_store_id,
            material_code
    ) a
    LEFT JOIN inventory_flow_robust_stat_50d r
      ON a.pos_store_id = r.pos_store_id
     AND a.material_code = r.material_code
),
recent_inventory_flow_trend AS (
    -- 近7天同峰型库存流水销售出库趋势
    SELECT
        s.pos_store_id,
        s.material_code,

        AVG(CASE WHEN COALESCE(c.day_type, 'normal') = 'peak'
                 THEN s.inventory_flow_sale_kg END) AS recent_7d_high_peak_stock_flow_avg_kg,

        AVG(CASE WHEN COALESCE(c.day_type, 'normal') = 'normal'
                 THEN s.inventory_flow_sale_kg END) AS recent_7d_low_peak_stock_flow_avg_kg,

        COUNT(DISTINCT CASE WHEN COALESCE(c.day_type, 'normal') = 'peak'
                            THEN s.biz_date END) AS recent_7d_high_peak_sale_days,

        COUNT(DISTINCT CASE WHEN COALESCE(c.day_type, 'normal') = 'normal'
                            THEN s.biz_date END) AS recent_7d_low_peak_sale_days,

        -- 近7天高峰库存流水合计：作为近7天高峰动促占比的分母
        SUM(CASE WHEN COALESCE(c.day_type, 'normal') = 'peak'
                 THEN s.inventory_flow_sale_kg ELSE 0 END) AS recent_7d_high_peak_stock_flow_sum_kg,

        -- 近7天低峰库存流水合计：作为近7天低峰动促占比的分母
        SUM(CASE WHEN COALESCE(c.day_type, 'normal') = 'normal'
                 THEN s.inventory_flow_sale_kg ELSE 0 END) AS recent_7d_low_peak_stock_flow_sum_kg
    FROM inventory_flow_sales_50d s
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
    WHERE s.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND s.biz_date < '${bizdate}'
      AND s.inventory_flow_sale_kg > 0
    GROUP BY
        s.pos_store_id,
        s.material_code
),
total_cap_calibration_raw AS (
    -- 牛肉物料级总量校准基础：库存流水偏差因子 + 近7天趋势 + 未来峰型
    SELECT
        c.pos_store_id,
        c.biz_date,
        c.material_code,
        c.material_base_unit_code,
        c.total_cap_kg,

        b.high_peak_bias_factor_raw,
        b.low_peak_bias_factor_raw,

        b.high_peak_stock_flow_avg_kg,
        b.high_peak_stock_flow_median_kg,
        b.high_peak_stock_flow_max_kg,
        b.low_peak_stock_flow_avg_kg,
        b.low_peak_stock_flow_median_kg,
        b.low_peak_stock_flow_max_kg,

        b.high_peak_sample_days,
        b.low_peak_sample_days,
        b.high_peak_50d_sample_days,
        b.low_peak_50d_sample_days,

        b.high_peak_stock_flow_sum_kg,
        b.high_peak_hist_pred_sum_kg,
        b.low_peak_stock_flow_sum_kg,
        b.low_peak_hist_pred_sum_kg,

        rt.recent_7d_high_peak_stock_flow_avg_kg,
        rt.recent_7d_low_peak_stock_flow_avg_kg,
        rt.recent_7d_high_peak_sale_days,
        rt.recent_7d_low_peak_sale_days,

        COALESCE(p.day_type, 'normal') AS day_type,
        COALESCE(p.peak_day_type, '低峰日') AS peak_day_type,
        COALESCE(p.demand_day_level, 'normal') AS demand_day_level,
        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(b.high_peak_sample_days, 0) >= 2
             AND NVL(b.high_peak_hist_pred_sum_kg, 0) >= 1
             AND NVL(b.high_peak_stock_flow_sum_kg, 0) > 0
            THEN b.high_peak_bias_factor_raw

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(b.low_peak_sample_days, 0) >= 3
             AND NVL(b.low_peak_hist_pred_sum_kg, 0) >= 1
             AND NVL(b.low_peak_stock_flow_sum_kg, 0) > 0
            THEN b.low_peak_bias_factor_raw

            ELSE NULL
        END AS stock_flow_factor_raw,
        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(b.high_peak_sample_days, 0) >= 2
             AND NVL(b.high_peak_stock_flow_avg_kg, 0) > 0
            THEN b.high_peak_stock_flow_avg_kg

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(b.low_peak_sample_days, 0) >= 3
             AND NVL(b.low_peak_stock_flow_avg_kg, 0) > 0
            THEN b.low_peak_stock_flow_avg_kg

            ELSE NULL
        END AS stock_flow_stat_ref_kg,
        CASE
            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(rt.recent_7d_high_peak_sale_days, 0) >= 2
             AND NVL(rt.recent_7d_high_peak_stock_flow_avg_kg, 0)
                 >= NVL(b.high_peak_stock_flow_avg_kg, 0) * 1.10
            THEN 1

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(rt.recent_7d_low_peak_sale_days, 0) >= 3
             AND NVL(rt.recent_7d_low_peak_stock_flow_avg_kg, 0)
                 >= NVL(b.low_peak_stock_flow_avg_kg, 0) * 1.10
            THEN 1

            ELSE 0
        END AS is_recent_trend_up
    FROM beef_total_cap c
    LEFT JOIN inventory_flow_bias_avg b
      ON c.pos_store_id = b.pos_store_id
     AND c.material_code = b.material_code
    LEFT JOIN recent_inventory_flow_trend rt
      ON c.pos_store_id = rt.pos_store_id
     AND c.material_code = rt.material_code
    LEFT JOIN calendar_day_type_future p
      ON c.biz_date = p.biz_date
),
total_cap_calibration AS (
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        material_base_unit_code,
        total_cap_kg,

        day_type,
        peak_day_type,
        demand_day_level,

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

        -- 本版低峰回到 new 口径：只保留下限兜底，不再设置低峰上限；高峰用历史稳健上下限夹逼
        CASE
            WHEN demand_day_level = 'holiday' THEN 0.90
            WHEN demand_day_level = 'peak' THEN 0.90
            ELSE 0.90
        END AS total_lower_factor,

        CASE
            WHEN demand_day_level = 'holiday' THEN 1.40
            WHEN demand_day_level = 'peak' THEN 1.10
            ELSE NULL
        END AS total_upper_factor,

        -- 历史动态上限：高峰不使用历史最大值，避免单日异常大值把上限撑高
        CASE
            WHEN demand_day_level = 'holiday'
            THEN GREATEST(
                NVL(high_peak_stock_flow_median_kg, 0) * 1.30,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.15,
                NVL(recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.05
            )

            WHEN demand_day_level = 'peak'
            THEN GREATEST(
                NVL(high_peak_stock_flow_median_kg, 0) * 1.20,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.10,
                NVL(recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.05
            )

            ELSE GREATEST(
                NVL(low_peak_stock_flow_median_kg, 0) * 1.10,
                NVL(recent_7d_low_peak_stock_flow_avg_kg, 0) * 1.05
            )
        END AS hist_dynamic_upper_kg
    FROM total_cap_calibration_raw
),
beef_total_cap_calibrated AS (
    -- 牛肉物料级修正总量：低峰：最终下限兜底，不做上限。高峰：预测为基础，用历史中位数、近14天均值、近7天均值构造上下限夹逼；不使用历史最大值。节假日：本轮暂不单独调整，继续使用沽清后预测
    SELECT
        c.pos_store_id,
        c.biz_date,
        c.material_code,
        c.material_base_unit_code,
        c.total_cap_kg,

        NVL(a.sellout_factor, 1.0) AS sellout_factor_for_total,
        NVL(a.sellout_risk_score, 0.0) AS sellout_risk_score,

        COALESCE(sf.demand_day_level, 'normal') AS demand_day_level,
        NVL(sf.total_lower_factor, 0.9) AS total_lower_factor,
        NVL(sf.total_upper_factor, 1.1) AS total_upper_factor,
        NVL(sf.hist_dynamic_upper_kg, 0) AS hist_dynamic_upper_kg,
        NVL(sf.stock_flow_factor, 1.0) AS stock_flow_factor,
        NVL(sf.stock_flow_stat_ref_kg, 0) AS stock_flow_stat_ref_kg,
        NVL(sf.is_recent_trend_up, 0) AS is_recent_trend_up,

        ROUND(
            CASE
                WHEN NVL(c.total_cap_kg, 0) <= 0 THEN 0

                -- 节假日：暂不调整，只保留沽清修正后的预测
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'holiday' THEN
                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)

                -- 高峰：预测为基础，用历史稳健上下限做夹逼；
                -- 上调看历史高参考，下调看历史中位数，避免十一店、十九店被 avg/recent7 托住
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak' THEN
                    CASE
                        -- 高峰样本不足时，不强行套历史护栏，直接沿用 new 口径
                        WHEN NVL(sf.high_peak_sample_days, 0) < 2
                        OR NVL(sf.high_peak_stock_flow_avg_kg, 0) <= 0
                        THEN
                            NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)

                        ELSE
                            LEAST(
                                -- 高峰最终上限：用历史承接能力控制，不用 total_cap_kg 做主上限
                                GREATEST(
                                    NVL(sf.high_peak_stock_flow_median_kg, 0) * 1.25,
                                    NVL(sf.high_peak_stock_flow_avg_kg, 0) * 1.15,
                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.10,
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0) * 1.05
                                ),

                                GREATEST(
                                    -- 高峰最低不低于 base 的 80%，避免被历史低值压得太狠
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0) * 0.80,

                                    -- base 根据历史预测差距做双向分层调整：
                                    -- 上调时用历史高参考，保证九十二店这类预测偏低门店能抬起来；
                                    -- 下调时用历史中位数；如果中位数为空/为0，则兜底使用高峰均值。
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)
                                    +
                                    (
                                        CASE
                                            -- 历史明显高于预测：上调用高参考值
                                            WHEN GREATEST(
                                                    NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                    NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                                )
                                                / GREATEST(
                                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                    0.1
                                                ) >= 1.05
                                            THEN GREATEST(
                                                    NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                    NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                                )

                                            -- 历史不高于预测：下调用高峰历史中位数作为稳健锚点；
                                            -- 如果中位数缺失，则使用高峰均值兜底，避免直接压到0
                                            ELSE
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                        END
                                        - NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)
                                    )
                                    *
                                    CASE
                                        -- 上调档位：仍用历史高参考判断
                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.40
                                        THEN 0.40

                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.20
                                        THEN 0.30

                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.05
                                        THEN 0.10

                                        -- 下调档位：改用中位数 / base 判断；
                                        -- 如果中位数缺失，则用高峰均值兜底
                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.95
                                        THEN 0.00

                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.85
                                        THEN 0.20

                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.70
                                        THEN 0.40

                                        -- 历史中位数明显低于预测：明显回落，但受 base * 0.80 保护
                                        ELSE 0.60
                                    END
                                )
                            )
                    END

                -- 低峰：回到 new 口径，不再使用 60/40 融合
                ELSE
                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)
            END
        , 6) AS total_corr_cap_kg_raw
    FROM beef_total_cap c
    LEFT JOIN beef_material_agg a
      ON c.pos_store_id = a.pos_store_id
     AND c.biz_date = a.biz_date
     AND c.material_code = a.material_code
    LEFT JOIN total_cap_calibration sf
      ON c.pos_store_id = sf.pos_store_id
     AND c.biz_date = sf.biz_date
     AND c.material_code = sf.material_code
),
beef_total_cap_calibrated_final AS (
    -- 最终限幅：低峰只保留下限兜底，不做上限；高峰已经在 raw 阶段完成分层抬升和历史上限控制，final 阶段不再二次强上限
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        material_base_unit_code,
        total_cap_kg,
        sellout_factor_for_total,
        sellout_risk_score,
        demand_day_level,
        total_lower_factor,
        total_upper_factor,
        hist_dynamic_upper_kg,
        stock_flow_factor,
        stock_flow_stat_ref_kg,
        is_recent_trend_up,
        total_corr_cap_kg_raw,
        ROUND(
            CASE
                WHEN total_cap_kg <= 0 THEN 0
                WHEN demand_day_level <> 'peak'
                 AND total_corr_cap_kg_raw < total_cap_kg * NVL(total_lower_factor, 0.9)
                THEN total_cap_kg * NVL(total_lower_factor, 0.9)
                -- 节假日当前 raw 阶段暂不调整，仍保留最终上限兜底，避免极端异常。
                WHEN demand_day_level = 'holiday'
                 AND total_corr_cap_kg_raw >
                     GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.4),
                         NVL(hist_dynamic_upper_kg, 0)
                     )
                THEN GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.4),
                         NVL(hist_dynamic_upper_kg, 0)
                     )

                ELSE total_corr_cap_kg_raw
            END
        , 6) AS total_corr_cap_kg
    FROM beef_total_cap_calibrated
),
customer_material_unit_code AS (
    SELECT
        customer_code,
        source_code,
        sap_code,
        unit_name AS order_unit_name,
        unit_code AS order_unit_code
    FROM (
        SELECT
            customer_code,
            source_code,
            sap_code,
            unit_name,
            unit_code,
            ROW_NUMBER() OVER (
                PARTITION BY customer_code, sap_code
                ORDER BY source_code, unit_code
            ) AS rn
        FROM argo_2.src_sealstock_gyl_t_customer_product_rel_hf
        WHERE ds = MAX_PT('argo_2.src_sealstock_gyl_t_customer_product_rel_hf')
          AND customer_code IS NOT NULL
          AND sap_code IS NOT NULL
    ) t
    WHERE rn = 1
),
material_unit AS (
    SELECT DISTINCT
        material_code,
        material_base_unit_code,
        material_base_unit_name,
        material_unit_code,
        material_unit_name,
        unit_denominator,
        unit_molecule
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
material_base_unit_one AS (
    -- 基础单位不依赖客户订货单位关系；即使客户物料关系未配置，仍可正常展示物料基础单位。
    SELECT
        material_code,
        material_base_unit_code,
        material_base_unit_name
    FROM (
        SELECT
            material_code,
            material_base_unit_code,
            material_base_unit_name,
            ROW_NUMBER() OVER (
                PARTITION BY material_code
                ORDER BY material_base_unit_code, material_base_unit_name
            ) AS rn
        FROM material_unit
        WHERE material_code IS NOT NULL
    ) t
    WHERE rn = 1
),
material_strategy_base AS (
    -- 菜品转物料后的基础策略量。forecast_qty_corr已经完成菜品级沽清修正，后续不再重复乘sellout_factor。
    SELECT
        a.store_code,
        a.pos_store_id,
        a.customer_code,
        a.biz_date,
        a.order_mode,
        a.combination_material_code,
        a.combination_material_alias,
        a.combination_base_unit,
        a.material_code,
        a.material_name,
        a.material_alias,
        a.part_group,
        a.part_code,
        a.ratio,
        a.ratio_sum,
        a.forecast_qty_raw,
        a.forecast_qty_corr,
        a.sellout_uplift_qty,
        a.raw_demand_kg,
        a.corr_demand_kg,
        a.raw_demand_kg AS material_strategy_kg,
        a.sellout_factor,
        a.sellout_risk_score,
        a.rule_version
    FROM beef_material_agg a
),
order_object_strategy_base AS (
    -- 组合物料先汇总全部有效组合明细需求，形成结构参考；最终总量基准来自 total_cap，并统一叠加沽清修正。
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        MAX(customer_code) AS customer_code,
        biz_date,
        'combination' AS order_mode,
        combination_material_code AS order_material_code,
        MAX(combination_material_alias) AS order_material_name,
        'combination' AS order_object_type,
        SUM(material_strategy_kg) AS base_strategy_kg,
        MAX(sellout_risk_score) AS sellout_risk_score,
        MAX(rule_version) AS rule_version
    FROM material_strategy_base
    WHERE order_mode = 'combination'
      AND combination_material_code IS NOT NULL
      AND NVL(ratio, 0) > 0
      AND NVL(ratio_sum, 0) > 0
    GROUP BY pos_store_id, biz_date, combination_material_code

    UNION ALL

    SELECT
        store_code,
        pos_store_id,
        customer_code,
        biz_date,
        order_mode,
        material_code AS order_material_code,
        material_name AS order_material_name,
        'independent' AS order_object_type,
        material_strategy_kg AS base_strategy_kg,
        sellout_risk_score,
        rule_version
    FROM material_strategy_base
    WHERE order_mode = 'independent'
       OR part_group = 'other'
),
historical_material_candidate_ranked AS (
    -- 历史动促映射复用未来预测完全相同的物料优先级规则；三拼/四拼保留全部并列最高优先级物料。
    SELECT
        r.*,
        NVL(p.material_priority, 0) AS material_priority,
        MAX(NVL(p.material_priority, 0)) OVER (
            PARTITION BY r.pos_store_id, r.dish_unicode
        ) AS max_material_priority
    FROM dish_material_candidate r
    LEFT JOIN material_priority_base p
      ON r.pos_store_id = p.pos_store_id
     AND r.dish_unicode = p.dish_unicode
     AND r.material_code = p.material_code
),
historical_selected_dish_material AS (
    SELECT *
    FROM historical_material_candidate_ranked
    WHERE material_priority = max_material_priority
),
dynamic_promo_dish_daily_raw AS (
    SELECT
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        CAST(a.dish_code AS STRING) AS dish_code,
        h.dish_unicode,
        a.busi_date AS biz_date,
        SUM(CAST(NVL(a.sale_quantity, 0) AS DOUBLE)) AS dynamic_promo_sale_qty
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di a
    LEFT JOIN org_mapping m1
      ON CAST(a.store_code AS STRING) = m1.store_code
    LEFT JOIN org_mapping m2
      ON CAST(a.store_code AS STRING) = m2.store_old_code
    JOIN (
        SELECT DISTINCT pos_store_id, dish_code, dish_unicode
        FROM historical_selected_dish_material
    ) h
      ON NVL(m1.pos_store_id, m2.pos_store_id) = h.pos_store_id
     AND CAST(a.dish_code AS STRING) = CAST(h.dish_code AS STRING)
    WHERE a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.ds < '${bizdate}'
      AND a.busi_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.busi_date < '${bizdate}'
      AND NVL(a.sale_quantity, 0) > 0
      AND NVL(CAST(a.is_ontask AS STRING), '0') IN ('1','是','Y','YES','TRUE','true')
    GROUP BY NVL(m1.pos_store_id, m2.pos_store_id), CAST(a.dish_code AS STRING), h.dish_unicode, a.busi_date
),
dynamic_promo_material_daily AS (
    -- 父物料菜按父物料总克重计算一次；三拼/四拼按各明细BOM分别计算后汇总到组合父物料；独立菜归自身物料。
    SELECT
        p.pos_store_id,
        p.biz_date,
        CASE
            WHEN m.is_combination_parent = 1 THEN m.combination_material_code
            WHEN m.order_mode = 'combination' AND NVL(m.ratio, 0) > 0 THEN m.combination_material_code
            ELSE m.material_code
        END AS order_material_code,
        SUM(
            p.dynamic_promo_sale_qty
            * NVL(m.serving_weight_kg, 0)
            / GREATEST(1.0 - NVL(m.loss_rate, 0), 0.01)
        ) AS dynamic_promo_material_kg
    FROM dynamic_promo_dish_daily_raw p
    JOIN historical_selected_dish_material m
      ON p.pos_store_id = m.pos_store_id
     AND p.dish_unicode = m.dish_unicode
    GROUP BY
        p.pos_store_id,
        p.biz_date,
        CASE
            WHEN m.is_combination_parent = 1 THEN m.combination_material_code
            WHEN m.order_mode = 'combination' AND NVL(m.ratio, 0) > 0 THEN m.combination_material_code
            ELSE m.material_code
        END
),
dynamic_promo_material_tagged_7d AS (
    SELECT
        p.pos_store_id,
        p.biz_date,
        p.order_material_code,
        p.dynamic_promo_material_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM dynamic_promo_material_daily p
    LEFT JOIN calendar_day_type_hist c
      ON p.biz_date = c.biz_date
    WHERE p.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND p.biz_date < '${bizdate}'
),
dynamic_promo_bias_7d AS (
    SELECT
        pos_store_id,
        order_material_code,
        SUM(CASE WHEN day_type='peak' THEN dynamic_promo_material_kg ELSE 0 END) AS high_peak_dynamic_promo_kg_7d,
        SUM(CASE WHEN day_type='normal' THEN dynamic_promo_material_kg ELSE 0 END) AS low_peak_dynamic_promo_kg_7d,
        COUNT(DISTINCT CASE WHEN day_type='peak' AND dynamic_promo_material_kg>0 THEN biz_date END) AS high_peak_dynamic_promo_days_7d,
        COUNT(DISTINCT CASE WHEN day_type='normal' AND dynamic_promo_material_kg>0 THEN biz_date END) AS low_peak_dynamic_promo_days_7d
    FROM dynamic_promo_material_tagged_7d
    GROUP BY pos_store_id, order_material_code
),
order_object_calibration_raw AS (
    SELECT
        o.*,
        tc.total_cap_kg,
        NVL(fc.sellout_factor, 1.0) AS sellout_factor_for_total,
        NVL(fc.sellout_risk_score, 0.0) AS sellout_risk_score_total,
        NVL(tc.total_cap_kg, o.base_strategy_kg) * NVL(fc.sellout_factor, 1.0) AS guardrail_base_kg,
        CASE
            WHEN tc.total_cap_kg IS NOT NULL THEN 'dwd_total_cap'
            ELSE 'material_strategy_fallback'
        END AS guardrail_base_source,
        p.week_day,
        COALESCE(p.day_type, 'normal') AS day_type,
        COALESCE(p.peak_day_type, '低峰日') AS peak_day_type,
        COALESCE(p.demand_day_level, 'normal') AS demand_day_level,
        NVL(p.is_holiday_start, 0) AS is_holiday_start,
        b.high_peak_bias_factor_raw,
        b.low_peak_bias_factor_raw,
        b.high_peak_stock_flow_avg_kg,
        b.high_peak_stock_flow_median_kg,
        b.high_peak_stock_flow_max_kg,
        b.low_peak_stock_flow_avg_kg,
        b.low_peak_stock_flow_median_kg,
        b.low_peak_stock_flow_max_kg,
        b.high_peak_sample_days,
        b.low_peak_sample_days,
        b.high_peak_stock_flow_sum_kg,
        b.low_peak_stock_flow_sum_kg,
        rt.recent_7d_high_peak_stock_flow_avg_kg,
        rt.recent_7d_low_peak_stock_flow_avg_kg,
        rt.recent_7d_high_peak_sale_days,
        rt.recent_7d_low_peak_sale_days,
        rt.recent_7d_high_peak_stock_flow_sum_kg,
        rt.recent_7d_low_peak_stock_flow_sum_kg,
        NVL(pm.high_peak_dynamic_promo_kg_7d, 0) AS high_peak_dynamic_promo_kg_7d,
        NVL(pm.low_peak_dynamic_promo_kg_7d, 0) AS low_peak_dynamic_promo_kg_7d,
        NVL(pm.high_peak_dynamic_promo_days_7d, 0) AS high_peak_dynamic_promo_days_7d,
        NVL(pm.low_peak_dynamic_promo_days_7d, 0) AS low_peak_dynamic_promo_days_7d,
        CASE WHEN NVL(rt.recent_7d_high_peak_stock_flow_sum_kg,0)<=0 THEN 0 ELSE LEAST(1.0,NVL(pm.high_peak_dynamic_promo_kg_7d,0)/rt.recent_7d_high_peak_stock_flow_sum_kg) END AS high_peak_dynamic_promo_ratio_7d,
        CASE WHEN NVL(rt.recent_7d_low_peak_stock_flow_sum_kg,0)<=0 THEN 0 ELSE LEAST(1.0,NVL(pm.low_peak_dynamic_promo_kg_7d,0)/rt.recent_7d_low_peak_stock_flow_sum_kg) END AS low_peak_dynamic_promo_ratio_7d,
        CASE WHEN COALESCE(p.day_type,'normal')='peak' THEN b.high_peak_bias_factor_raw ELSE b.low_peak_bias_factor_raw END AS stock_flow_factor_raw,
        CASE WHEN COALESCE(p.day_type,'normal')='peak' THEN b.high_peak_stock_flow_avg_kg ELSE b.low_peak_stock_flow_avg_kg END AS stock_flow_stat_ref_kg
    FROM order_object_strategy_base o
    LEFT JOIN beef_total_cap tc
      ON o.pos_store_id = tc.pos_store_id
     AND o.biz_date = tc.biz_date
     AND o.order_material_code = tc.material_code
    LEFT JOIN inventory_flow_bias_avg b
      ON o.pos_store_id=b.pos_store_id AND o.order_material_code=b.material_code
    LEFT JOIN recent_inventory_flow_trend rt
      ON o.pos_store_id=rt.pos_store_id AND o.order_material_code=rt.material_code
    LEFT JOIN dynamic_promo_bias_7d pm
      ON o.pos_store_id=pm.pos_store_id AND o.order_material_code=pm.order_material_code
    LEFT JOIN beef_material_agg fc
      ON o.pos_store_id = fc.pos_store_id
     AND o.biz_date = fc.biz_date
     AND o.order_material_code = fc.material_code
    LEFT JOIN future_date_profile p
      ON o.biz_date=p.biz_date
),
order_object_calibration AS (
    SELECT
        a.*,
        CASE WHEN stock_flow_factor_raw IS NULL THEN 1.0 WHEN stock_flow_factor_raw<0.8 THEN 0.8 WHEN stock_flow_factor_raw>1.2 THEN 1.2 ELSE stock_flow_factor_raw END AS stock_flow_factor,
        CASE
            WHEN demand_day_level IN ('holiday','peak') AND high_peak_dynamic_promo_days_7d<2 THEN 1.0
            WHEN demand_day_level='normal' AND low_peak_dynamic_promo_days_7d<2 THEN 1.0
            WHEN demand_day_level IN ('holiday','peak') AND high_peak_dynamic_promo_kg_7d<1.0 THEN 1.0
            WHEN demand_day_level='normal' AND low_peak_dynamic_promo_kg_7d<1.0 THEN 1.0
            WHEN demand_day_level='holiday' THEN 1.0-(1.0-(CASE WHEN high_peak_dynamic_promo_ratio_7d<=0.05 THEN 1.00 WHEN high_peak_dynamic_promo_ratio_7d<=0.10 THEN 0.95 WHEN high_peak_dynamic_promo_ratio_7d<=0.20 THEN 0.90 WHEN high_peak_dynamic_promo_ratio_7d<=0.30 THEN 0.85 WHEN high_peak_dynamic_promo_days_7d>=3 AND high_peak_dynamic_promo_kg_7d>=5 THEN 0.80 ELSE 0.85 END))*0.50
            WHEN demand_day_level='peak' THEN 1.0-(1.0-(CASE WHEN high_peak_dynamic_promo_ratio_7d<=0.05 THEN 1.00 WHEN high_peak_dynamic_promo_ratio_7d<=0.10 THEN 0.95 WHEN high_peak_dynamic_promo_ratio_7d<=0.20 THEN 0.90 WHEN high_peak_dynamic_promo_ratio_7d<=0.30 THEN 0.85 WHEN high_peak_dynamic_promo_days_7d>=3 AND high_peak_dynamic_promo_kg_7d>=5 THEN 0.80 ELSE 0.85 END))*0.80
            ELSE CASE WHEN low_peak_dynamic_promo_ratio_7d<=0.05 THEN 1.00 WHEN low_peak_dynamic_promo_ratio_7d<=0.10 THEN 0.95 WHEN low_peak_dynamic_promo_ratio_7d<=0.20 THEN 0.90 WHEN low_peak_dynamic_promo_ratio_7d<=0.30 THEN 0.85 WHEN low_peak_dynamic_promo_days_7d>=3 AND low_peak_dynamic_promo_kg_7d>=5 THEN 0.80 ELSE 0.85 END
        END AS dynamic_promo_factor,
        CASE WHEN demand_day_level='holiday' THEN 0.90 WHEN demand_day_level='peak' THEN 0.85 ELSE 0.80 END AS total_lower_factor,
        CASE WHEN demand_day_level='holiday' THEN 1.40 WHEN demand_day_level='peak' THEN 1.35 ELSE 1.30 END AS total_upper_factor,
        CASE
            WHEN demand_day_level='holiday' AND is_holiday_start=1 THEN GREATEST(NVL(high_peak_stock_flow_max_kg,0)*1.05,NVL(high_peak_stock_flow_median_kg,0)*1.50,NVL(high_peak_stock_flow_avg_kg,0)*1.30)
            WHEN demand_day_level='holiday' THEN LEAST(NVL(high_peak_stock_flow_max_kg,0)*1.05,GREATEST(NVL(high_peak_stock_flow_median_kg,0)*1.50,NVL(high_peak_stock_flow_avg_kg,0)*1.30))
            WHEN demand_day_level='peak' THEN GREATEST(NVL(high_peak_stock_flow_median_kg,0)*1.35,NVL(high_peak_stock_flow_avg_kg,0)*1.15,NVL(recent_7d_high_peak_stock_flow_avg_kg,0)*1.05)
            ELSE GREATEST(NVL(low_peak_stock_flow_median_kg,0)*1.25,NVL(recent_7d_low_peak_stock_flow_avg_kg,0)*1.30)
        END AS hist_dynamic_upper_kg
    FROM order_object_calibration_raw a
),
order_object_guardrail_raw AS (
    SELECT
        c.*,
        ROUND(
            CASE
                WHEN guardrail_base_kg<=0 THEN 0
                WHEN demand_day_level='holiday' THEN GREATEST(
                    guardrail_base_kg,
                    guardrail_base_kg*0.8+GREATEST(NVL(stock_flow_stat_ref_kg,0)*dynamic_promo_factor,NVL(high_peak_stock_flow_median_kg,0),NVL(recent_7d_high_peak_stock_flow_avg_kg,0),NVL(high_peak_stock_flow_max_kg,0))*0.2,
                    CASE WHEN is_holiday_start=1 AND NVL(high_peak_stock_flow_max_kg,0)>=20 AND guardrail_base_kg>=15 THEN guardrail_base_kg*0.2+NVL(high_peak_stock_flow_max_kg,0)*0.8 ELSE 0 END
                )
                WHEN NVL(stock_flow_stat_ref_kg,0)<=0 THEN guardrail_base_kg*stock_flow_factor*dynamic_promo_factor
                WHEN demand_day_level='peak' THEN (guardrail_base_kg*stock_flow_factor*dynamic_promo_factor)*0.7+stock_flow_stat_ref_kg*dynamic_promo_factor*0.3
                WHEN demand_day_level='normal' AND NVL(week_day,'') IN ('周三','星期三','Wednesday','WEDNESDAY','3') THEN (guardrail_base_kg*stock_flow_factor*dynamic_promo_factor*0.6+stock_flow_stat_ref_kg*dynamic_promo_factor*0.4)*1.1
                ELSE guardrail_base_kg*stock_flow_factor*dynamic_promo_factor*0.6+stock_flow_stat_ref_kg*dynamic_promo_factor*0.4
            END,6
        ) AS guardrail_strategy_raw_kg
    FROM order_object_calibration c
),
order_object_guardrail AS (
    SELECT
        g.*,
        ROUND(guardrail_base_kg*total_lower_factor,6) AS guardrail_lower_kg,
        ROUND(GREATEST(guardrail_base_kg*total_upper_factor,NVL(hist_dynamic_upper_kg,0)),6) AS guardrail_upper_kg,
        ROUND(
            CASE
                WHEN guardrail_base_kg<=0 THEN 0
                WHEN guardrail_strategy_raw_kg<guardrail_base_kg*total_lower_factor THEN guardrail_base_kg*total_lower_factor
                WHEN guardrail_strategy_raw_kg>GREATEST(guardrail_base_kg*total_upper_factor,NVL(hist_dynamic_upper_kg,0)) THEN GREATEST(guardrail_base_kg*total_upper_factor,NVL(hist_dynamic_upper_kg,0))
                ELSE guardrail_strategy_raw_kg
            END,6
        ) AS guardrail_strategy_kg
    FROM order_object_guardrail_raw g
),
combination_detail_strategy AS (
    SELECT
        s.store_code,s.pos_store_id,s.customer_code,s.biz_date,s.order_mode,
        s.combination_material_code,s.combination_material_alias,s.combination_base_unit,
        s.material_code AS detail_material_code,s.material_name AS detail_material_name,
        s.material_alias AS detail_material_alias,s.part_code AS detail_part_code,
        CAST(s.ratio AS DOUBLE) AS detail_ratio,CAST(s.ratio_sum AS DOUBLE) AS ratio_sum,
        s.material_strategy_kg AS detail_strategy_kg,s.sellout_risk_score,s.rule_version
    FROM material_strategy_base s
    WHERE s.order_mode='combination' AND NVL(s.ratio,0)>0 AND NVL(s.ratio_sum,0)>0
),
combination_scheme_anchor AS (
    -- 方案锚点逻辑保持不变；护栏参数在生成明细方案前已经计算完成。
    SELECT
        d.*,
        d.detail_material_code AS anchor_material_code,
        d.detail_material_name AS anchor_material_name,
        d.detail_material_alias AS anchor_material_alias,
        d.detail_part_code AS anchor_part_code,
        d.detail_ratio AS anchor_ratio,
        d.detail_strategy_kg AS anchor_strategy_kg,
        d.detail_strategy_kg/d.detail_ratio AS unit_kg,
        d.detail_strategy_kg/d.detail_ratio*d.ratio_sum AS scheme_raw_total_kg,
        g.guardrail_lower_kg,
        g.guardrail_strategy_kg,
        GREATEST(g.guardrail_lower_kg,g.guardrail_strategy_kg) AS guardrail_cap_kg,
        CASE
            WHEN d.detail_strategy_kg/d.detail_ratio*d.ratio_sum<g.guardrail_lower_kg THEN g.guardrail_lower_kg
            WHEN d.detail_strategy_kg/d.detail_ratio*d.ratio_sum>GREATEST(g.guardrail_lower_kg,g.guardrail_strategy_kg) THEN GREATEST(g.guardrail_lower_kg,g.guardrail_strategy_kg)
            ELSE d.detail_strategy_kg/d.detail_ratio*d.ratio_sum
        END AS scheme_guarded_total_kg
    FROM combination_detail_strategy d
    JOIN order_object_guardrail g
      ON d.pos_store_id=g.pos_store_id AND d.biz_date=g.biz_date
     AND d.combination_material_code=g.order_material_code
     AND g.order_object_type='combination'
    WHERE d.detail_ratio>0 AND d.detail_strategy_kg>0
),
combination_scheme_detail AS (
    SELECT
        a.store_code,a.pos_store_id,a.customer_code,a.biz_date,a.order_mode,
        a.combination_material_code,a.combination_material_alias,a.combination_base_unit,
        a.anchor_material_code,a.anchor_material_name,a.anchor_material_alias,a.anchor_part_code,a.anchor_ratio,a.anchor_strategy_kg,
        a.scheme_raw_total_kg,a.scheme_guarded_total_kg,a.guardrail_lower_kg,a.guardrail_cap_kg,
        d.detail_material_code,d.detail_material_name,d.detail_material_alias,d.detail_part_code,d.detail_ratio,d.detail_strategy_kg,
        CASE WHEN a.scheme_raw_total_kg<=0 THEN 0 ELSE a.unit_kg*d.detail_ratio*a.scheme_guarded_total_kg/a.scheme_raw_total_kg END AS scheme_detail_kg,
        ABS(CASE WHEN a.scheme_raw_total_kg<=0 THEN 0 ELSE a.unit_kg*d.detail_ratio*a.scheme_guarded_total_kg/a.scheme_raw_total_kg END-NVL(d.detail_strategy_kg,0)) AS detail_deviation_kg,
        GREATEST(NVL(a.sellout_risk_score,0),NVL(d.sellout_risk_score,0)) AS sellout_risk_score,
        a.rule_version
    FROM combination_scheme_anchor a
    JOIN combination_detail_strategy d
      ON a.pos_store_id=d.pos_store_id AND a.biz_date=d.biz_date
     AND a.combination_material_code=d.combination_material_code
),
combination_scheme_summary AS (
    SELECT
        store_code,pos_store_id,customer_code,biz_date,MAX(order_mode) AS order_mode,
        combination_material_code,MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,anchor_material_code,
        MAX(anchor_material_name) AS anchor_material_name,
        MAX(anchor_material_alias) AS anchor_material_alias,
        MAX(anchor_part_code) AS anchor_part_code,
        COUNT(DISTINCT detail_material_code) AS scheme_detail_cnt,
        CASE
            WHEN COUNT(DISTINCT detail_material_code) >= 2
            THEN CONCAT('SCHEME_',anchor_material_code)
            ELSE CAST(NULL AS STRING)
        END AS scheme_code,
        CASE
            WHEN COUNT(DISTINCT detail_material_code) >= 2
            THEN CONCAT(
                '以',
                COALESCE(
                    MAX(anchor_material_alias),
                    MAX(anchor_material_name),
                    anchor_material_code
                ),
                '为主'
            )
            ELSE CAST(NULL AS STRING)
        END AS scheme_name,
        MAX(scheme_guarded_total_kg) AS scheme_total_kg,
        SUM(detail_deviation_kg) AS scheme_deviation_kg,
        SUM(detail_strategy_kg) AS detail_strategy_total_kg,
        -- 部位识别全部使用稳定物料编码，不再依赖嫩肉/吊龙/肥拼等可变别名。
        MAX(CASE WHEN detail_part_code='4067300' THEN scheme_detail_kg END) AS scheme_tender_kg,
        MAX(CASE WHEN detail_part_code='4067301' THEN scheme_detail_kg END) AS scheme_dragon_kg,
        MAX(CASE WHEN detail_part_code='4066735' THEN scheme_detail_kg END) AS scheme_fat_kg,
        MAX(CASE WHEN detail_part_code='4067300' THEN detail_strategy_kg END) AS tender_strategy_kg,
        MAX(CASE WHEN detail_part_code='4067301' THEN detail_strategy_kg END) AS dragon_strategy_kg,
        MAX(CASE WHEN detail_part_code='4066735' THEN detail_strategy_kg END) AS fat_strategy_kg,
        MAX(sellout_risk_score) AS sellout_risk_score,MAX(rule_version) AS rule_version
    FROM combination_scheme_detail
    GROUP BY store_code,pos_store_id,customer_code,biz_date,combination_material_code,anchor_material_code
),
best_combination_scheme AS (
    SELECT * FROM (
        SELECT s.*,ROW_NUMBER() OVER (
            PARTITION BY pos_store_id,biz_date,combination_material_code
            ORDER BY scheme_deviation_kg ASC,ABS(scheme_total_kg-detail_strategy_total_kg) ASC,anchor_material_code ASC
        ) AS rn
        FROM combination_scheme_summary s
    ) t WHERE rn=1
),
combination_result AS (
    SELECT
        b.store_code,b.pos_store_id,b.customer_code,b.biz_date,'combination' AS order_mode,
        b.combination_material_code AS material_code,b.combination_material_alias AS material_name,
        '组合物料' AS part_group,b.combination_material_code AS part_code,b.scheme_total_kg AS strategy_kg,
        CASE WHEN b.scheme_total_kg<=0 THEN 0 ELSE ROUND(b.scheme_total_kg*2,0)/2.0 END AS final_order_kg,
        b.scheme_code,b.scheme_name,b.scheme_deviation_kg,b.scheme_tender_kg,b.scheme_dragon_kg,b.scheme_fat_kg,
        b.tender_strategy_kg,b.dragon_strategy_kg,b.fat_strategy_kg,b.sellout_risk_score,b.rule_version
    FROM best_combination_scheme b
),
independent_main_result AS (
    SELECT
        s.store_code,s.pos_store_id,s.customer_code,s.biz_date,s.order_mode,s.material_code,s.material_name,s.part_group,s.part_code,
        g.guardrail_strategy_kg AS strategy_kg,
        CASE WHEN g.guardrail_strategy_kg<=0 THEN 0 ELSE ROUND(g.guardrail_strategy_kg*2,0)/2.0 END AS final_order_kg,
        CAST(NULL AS STRING),CAST(NULL AS STRING),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),
        CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),s.sellout_risk_score,s.rule_version
    FROM material_strategy_base s
    JOIN order_object_guardrail g
      ON s.pos_store_id=g.pos_store_id AND s.biz_date=g.biz_date AND s.material_code=g.order_material_code
    WHERE s.order_mode='independent' AND s.part_group='main'
),
other_material_result AS (
    SELECT
        s.store_code,s.pos_store_id,s.customer_code,s.biz_date,s.order_mode,s.material_code,s.material_name,s.part_group,s.part_code,
        g.guardrail_strategy_kg AS strategy_kg,
        CASE WHEN g.guardrail_strategy_kg<=0 THEN 0 WHEN g.guardrail_strategy_kg<0.5 THEN 0.5 ELSE ROUND(g.guardrail_strategy_kg*2,0)/2.0 END AS final_order_kg,
        CAST(NULL AS STRING),CAST(NULL AS STRING),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),
        CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),CAST(NULL AS DOUBLE),s.sellout_risk_score,s.rule_version
    FROM material_strategy_base s
    JOIN order_object_guardrail g
      ON s.pos_store_id=g.pos_store_id AND s.biz_date=g.biz_date AND s.material_code=g.order_material_code
    WHERE s.part_group='other'
),
formal_order_result AS (
    SELECT * FROM combination_result
    UNION ALL SELECT * FROM independent_main_result
    UNION ALL SELECT * FROM other_material_result
)

SELECT
    COALESCE(sm.store_code, stm.store_code, r.store_code, o.store_code) AS store_code,
    COALESCE(sm.store_name, stm.store_name, o.store_name) AS store_name,
    r.pos_store_id,
    COALESCE(sm.customer_code, stm.customer_code, r.customer_code, o.customer_code) AS customer_code,
    r.biz_date,
    r.order_mode,
    r.material_code,
    COALESCE(sm.material_name, r.material_name) AS material_name,
    r.part_group,
    r.part_code,
    cm.source_code,
    ROUND(r.strategy_kg, 6) AS strategy_kg,
    ROUND(r.final_order_kg, 6) AS final_order_kg,
    CASE
        WHEN mu.unit_molecule IS NULL OR mu.unit_molecule = 0 THEN NULL
        ELSE ROUND(
            r.final_order_kg
            * CAST(mu.unit_denominator AS DOUBLE)
            / CAST(mu.unit_molecule AS DOUBLE)
        , 6)
    END AS final_order_open_unit,
    r.scheme_code,
    r.scheme_name,
    ROUND(r.scheme_deviation_kg, 6) AS scheme_deviation_kg,
    ROUND(r.scheme_tender_kg, 6) AS scheme_tender_kg,
    ROUND(r.scheme_dragon_kg, 6) AS scheme_dragon_kg,
    ROUND(r.scheme_fat_kg, 6) AS scheme_fat_kg,
    ROUND(r.tender_strategy_kg, 6) AS tender_strategy_kg,
    ROUND(r.dragon_strategy_kg, 6) AS dragon_strategy_kg,
    ROUND(r.fat_strategy_kg, 6) AS fat_strategy_kg,
    ROUND(r.sellout_risk_score, 6) AS sellout_risk_score,
    COALESCE(p.peak_day_type, '低峰日') AS peak_day_type,
    COALESCE(mub.material_base_unit_code, mu.material_base_unit_code) AS material_base_unit_code,
    COALESCE(mub.material_base_unit_name, mu.material_base_unit_name) AS material_base_unit_name,
    cm.order_unit_code,
    cm.order_unit_name,
    r.rule_version,
    GETDATE() AS etl_time
FROM formal_order_result r
LEFT JOIN store_material sm
  ON r.pos_store_id = sm.pos_store_id
 AND r.material_code = sm.material_code
LEFT JOIN store_master stm
  ON r.pos_store_id = stm.pos_store_id
LEFT JOIN org_mapping o
  ON r.pos_store_id = o.pos_store_id
LEFT JOIN future_date_profile p
  ON r.biz_date = p.biz_date
LEFT JOIN customer_material_unit_code cm
  ON COALESCE(sm.customer_code, stm.customer_code, r.customer_code, o.customer_code) = cm.customer_code
 AND r.material_code = cm.sap_code
LEFT JOIN material_unit mu
  ON r.material_code = mu.material_code
 AND cm.order_unit_code = mu.material_unit_code
LEFT JOIN material_base_unit_one mub
  ON r.material_code = mub.material_code
;