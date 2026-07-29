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

-- CREATE TABLE IF NOT EXISTS ads_beef_order_plan_di (
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     pos_store_id STRING COMMENT 'POS门店编码（主键口径）',
--     biz_date STRING COMMENT '订货日期',
--     scheme_code STRING COMMENT '策略编码',
--     scheme_name STRING COMMENT '策略名称',
--     peak_day_type STRING COMMENT '高低峰日类型',

--     forecast_raw_total_kg DOUBLE COMMENT '菜品预测未做沽清修正映射后的原始总需求公斤数',
--     part_raw_unconstrained_kg STRING COMMENT '原始预测口径下，各部位未受总量cap约束的全天需求分布',
--     part_raw_constrained_kg STRING COMMENT '原始预测口径下，各部位受总量cap约束的全天需求分布',
--     part_corr_constrained_kg STRING COMMENT '按原始部位结构，在total_corr_cap_kg约束下的全天分布',
--     part_corr_constrained_kg_1 STRING COMMENT '按原始部位结构，在修正后总量cap约束下得到的第一次配送分布',
--     part_corr_constrained_kg_2 STRING COMMENT '按原始部位结构，在修正后总量cap约束下得到的第二次配送分布',

--     sellout_risk_score DOUBLE COMMENT '沽清风险系数',
--     sellout_factor DOUBLE COMMENT '沽清修正倍数',
--     main_total_kg DOUBLE COMMENT '最终约束后主三部位总公斤数',
--     other_total_kg DOUBLE COMMENT '最终约束后其他部位总公斤数',
--     total_constrained_kg DOUBLE COMMENT '最终约束后全部部位总公斤数',

--     delivery_ratio_1 DOUBLE COMMENT '第一次配送比例',
--     delivery_ratio_2 DOUBLE COMMENT '第二次配送比例',

--     tender_delta_kg DOUBLE COMMENT '嫩肉相对原始需求偏移量kg',
--     fat_delta_kg DOUBLE COMMENT '肥胼相对原始需求偏移量kg',
--     dragon_delta_kg DOUBLE COMMENT '吊龙相对原始需求偏移量kg',

--     total_cap_kg DOUBLE COMMENT '鲜牛肉预测总量kg',
--     total_corr_cap_kg DOUBLE COMMENT '沽清修正后鲜牛肉预测总量kg',
--     qty_1_kg DOUBLE COMMENT '按total_corr_cap_kg第一次配送总公斤数',
--     qty_2_kg DOUBLE COMMENT '按total_corr_cap_kg第二次配送总公斤数',
--     scheme_cap_gap_kg DOUBLE COMMENT '方案容量剩余kg',

--     is_main_capped BIGINT COMMENT '主部位是否触发容量压缩',
--     is_other_capped BIGINT COMMENT '其他部位是否触发容量压缩',

--     material_base_unit_code STRING COMMENT '物料基本单位',
--     etl_time DATETIME COMMENT '数据时间'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='鲜牛肉订货方案表')
-- ;

INSERT OVERWRITE TABLE argo_2.ads_beef_order_plan_di PARTITION (ds='${bizdate}')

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
    -- 读取门店-菜品-部位-克重结果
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
rule_dish_beef_weight AS (
    -- 门店-菜品单份鲜牛肉总克重：多部位菜品先汇总，避免动促销量换算时重复放大
    SELECT
        pos_store_id,
        dish_code,
        dish_unicode,
        SUM(NVL(beef_gram_per_serving, 0)) AS beef_gram_per_serving
    FROM rule_active
    GROUP BY
        pos_store_id,
        dish_code,
        dish_unicode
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
new_store_whitelist AS (
    -- 新开店/迁移店白名单：历史经营不足时允许通过部位规则
    SELECT '北京六十一店' AS store_name
    UNION ALL
    SELECT '北京九十二店'
    UNION ALL
    SELECT '北京二十六店'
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
    LEFT JOIN store_main_part_forbid forb
      ON f.store_code = forb.store_code
     AND f.part_code = forb.part_code
     AND forb.is_active = 1
     AND '${bizdate}' BETWEEN forb.effective_start_date AND forb.effective_end_date
    LEFT JOIN org_mapping om
      ON f.pos_store_id = om.pos_store_id
    LEFT JOIN new_store_whitelist nw
      ON om.store_name = nw.store_name
    WHERE f.rn = 1
      AND forb.part_code IS NULL
      AND (
            h.dish_unicode IS NOT NULL      -- 历史有销量，按原逻辑通过
           OR nw.store_name IS NOT NULL     -- 新售菜品，强制通过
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
dynamic_promo_dish_daily_raw AS (
    -- 动促菜品日销量：使用菜品短编码匹配当前鲜牛肉菜品范围
    -- 先汇总到门店-业务日-菜品，避免同一菜品存在多条任务记录时在后续规则关联中重复
    SELECT
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        t.dish_code,
        t.dish_unicode,
        a.busi_date AS biz_date,
        SUM(CAST(NVL(a.sale_quantity, 0) AS DOUBLE)) AS dynamic_promo_sale_qty
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di a
    LEFT JOIN org_mapping m1
      ON CAST(a.store_code AS STRING) = m1.store_code
    LEFT JOIN org_mapping m2
      ON CAST(a.store_code AS STRING) = m2.store_old_code
    JOIN target_dish t
      ON NVL(m1.pos_store_id, m2.pos_store_id) = t.pos_store_id
     AND CAST(a.dish_code AS STRING) = CAST(t.dish_code AS STRING)
    WHERE a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.ds < '${bizdate}'
      AND a.busi_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.busi_date < '${bizdate}'
      AND NVL(a.sale_quantity, 0) > 0
      AND NVL(CAST(a.is_ontask AS STRING), '0') IN ('1', '是', 'Y', 'YES', 'TRUE', 'true')
    GROUP BY
        NVL(m1.pos_store_id, m2.pos_store_id),
        t.dish_code,
        t.dish_unicode,
        a.busi_date
),
dynamic_promo_beef_daily AS (
    -- 动促菜品销量换算为鲜牛肉消耗公斤数，换算口径与预测需求保持一致
    SELECT
        p.pos_store_id,
        p.biz_date,
        SUM(
            p.dynamic_promo_sale_qty
            * NVL(w.beef_gram_per_serving, 0)
            / 1000.0
            / 0.95
        ) AS dynamic_promo_beef_kg
    FROM dynamic_promo_dish_daily_raw p
    JOIN rule_dish_beef_weight w
      ON p.pos_store_id = w.pos_store_id
     AND p.dish_code = w.dish_code
     AND p.dish_unicode = w.dish_unicode
    GROUP BY
        p.pos_store_id,
        p.biz_date
),
dynamic_promo_beef_tagged_7d AS (
    -- 近7天动促鲜牛肉消耗按高低峰打标，用于构造开货负反馈
    SELECT
        p.pos_store_id,
        p.biz_date,
        p.dynamic_promo_beef_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM dynamic_promo_beef_daily p
    LEFT JOIN calendar_day_type_hist c
      ON p.biz_date = c.biz_date
    WHERE p.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND p.biz_date < '${bizdate}'
),
dynamic_promo_bias_7d AS (
    -- 动促占库存流水销售出库的比例。占比越高，越说明历史销量中存在依赖促销消化的部分
    SELECT
        p.pos_store_id,
        SUM(CASE WHEN p.day_type = 'peak' THEN p.dynamic_promo_beef_kg ELSE 0 END) AS high_peak_dynamic_promo_beef_kg_7d,
        SUM(CASE WHEN p.day_type = 'normal' THEN p.dynamic_promo_beef_kg ELSE 0 END) AS low_peak_dynamic_promo_beef_kg_7d,
        COUNT(DISTINCT CASE WHEN p.day_type = 'peak' AND p.dynamic_promo_beef_kg > 0 THEN p.biz_date END) AS high_peak_dynamic_promo_days_7d,
        COUNT(DISTINCT CASE WHEN p.day_type = 'normal' AND p.dynamic_promo_beef_kg > 0 THEN p.biz_date END) AS low_peak_dynamic_promo_days_7d
    FROM dynamic_promo_beef_tagged_7d p
    GROUP BY p.pos_store_id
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
    -- 历史预测总量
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
        NVL(pm.high_peak_dynamic_promo_beef_kg_7d, 0) AS high_peak_dynamic_promo_beef_kg_7d,
        NVL(pm.low_peak_dynamic_promo_beef_kg_7d, 0) AS low_peak_dynamic_promo_beef_kg_7d,
        NVL(pm.high_peak_dynamic_promo_days_7d, 0) AS high_peak_dynamic_promo_days_7d,
        NVL(pm.low_peak_dynamic_promo_days_7d, 0) AS low_peak_dynamic_promo_days_7d,
        CASE
            WHEN NVL(ib7.high_peak_inventory_flow_sum_7d_kg, 0) <= 0 THEN 0
            ELSE LEAST(
                1.0,
                NVL(pm.high_peak_dynamic_promo_beef_kg_7d, 0)
                / ib7.high_peak_inventory_flow_sum_7d_kg
            )
        END AS high_peak_dynamic_promo_ratio_7d,
        CASE
            WHEN NVL(ib7.low_peak_inventory_flow_sum_7d_kg, 0) <= 0 THEN 0
            ELSE LEAST(
                1.0,
                NVL(pm.low_peak_dynamic_promo_beef_kg_7d, 0)
                / ib7.low_peak_inventory_flow_sum_7d_kg
            )
        END AS low_peak_dynamic_promo_ratio_7d,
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
    LEFT JOIN dynamic_promo_bias_7d pm
      ON c.pos_store_id = pm.pos_store_id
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
        high_peak_dynamic_promo_beef_kg_7d,
        low_peak_dynamic_promo_beef_kg_7d,
        high_peak_dynamic_promo_days_7d,
        low_peak_dynamic_promo_days_7d,
        high_peak_dynamic_promo_ratio_7d,
        low_peak_dynamic_promo_ratio_7d,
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
			-- 高峰日和节假日使用高峰型动促数据；
			-- 同峰型动促少于2天，认为可能是偶发活动，不触发负反馈
			WHEN demand_day_level IN ('holiday', 'peak')
			 AND NVL(high_peak_dynamic_promo_days_7d, 0) < 2
			THEN 1.0
			-- 普通日使用低峰型动促数据；
			-- 同峰型动促少于2天，不触发负反馈
			WHEN demand_day_level = 'normal'
			 AND NVL(low_peak_dynamic_promo_days_7d, 0) < 2
			THEN 1.0
			-- 高峰型动促鲜牛肉累计不足1kg，影响较小，不触发
			WHEN demand_day_level IN ('holiday', 'peak')
			 AND NVL(high_peak_dynamic_promo_beef_kg_7d, 0) < 1.0
			THEN 1.0
			-- 低峰型动促鲜牛肉累计不足1kg，影响较小，不触发
			WHEN demand_day_level = 'normal'
			 AND NVL(low_peak_dynamic_promo_beef_kg_7d, 0) < 1.0
			THEN 1.0
			ELSE
				CASE
					WHEN demand_day_level = 'holiday' THEN
						1.0
						-
						(
							1.0
							-
							CASE
								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.05
								THEN 1.00

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.10
								THEN 0.95

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.20
								THEN 0.90

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.30
								THEN 0.85

								-- 超过30%且持续性、绝对量均较高，认为明显依赖动促消化
								WHEN NVL(high_peak_dynamic_promo_days_7d, 0) >= 3
								 AND NVL(high_peak_dynamic_promo_beef_kg_7d, 0) >= 5.0
								THEN 0.80

								-- 超过30%，但持续天数或绝对量不足，暂按0.85
								ELSE 0.85
							END
						) * 0.50
					WHEN demand_day_level = 'peak' THEN
						1.0
						-
						(
							1.0
							-
							CASE
								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.05
								THEN 1.00

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.10
								THEN 0.95

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.20
								THEN 0.90

								WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.30
								THEN 0.85

								WHEN NVL(high_peak_dynamic_promo_days_7d, 0) >= 3
								 AND NVL(high_peak_dynamic_promo_beef_kg_7d, 0) >= 5.0
								THEN 0.80

								ELSE 0.85
							END
						) * 0.80
					ELSE
						CASE
							WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.05
							THEN 1.00

							WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.10
							THEN 0.95

							WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.20
							THEN 0.90

							WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.30
							THEN 0.85

							WHEN NVL(low_peak_dynamic_promo_days_7d, 0) >= 3
							 AND NVL(low_peak_dynamic_promo_beef_kg_7d, 0) >= 5.0
							THEN 0.80

							ELSE 0.85
						END
				END
		END AS dynamic_promo_factor,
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
        NVL(sf.dynamic_promo_factor, 1.0) AS dynamic_promo_factor,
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
                            NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0),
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
                    * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                -- 高峰日：使用 70/30 近7天高峰库存流水均值融合；
                -- 当前阶段只做偏低抬升，不做偏高压低，避免误伤预测长期偏低但高峰承接增强的门店。
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak' THEN
                    CASE
                        -- 情况1：factor < 1，说明近7天库存流水相对历史预测偏低；
                        -- 但高峰日不能继续被 factor 压低，给明显偏低门店一个统计下限
                        WHEN NVL(sf.stock_flow_factor_raw, 1.0) < 1.0
                        AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0
                        AND GREATEST(
                                NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 1.10,
                                NVL(sf.high_peak_stock_flow_median_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0)* 1.10
                            )
                            >
                            (
                                (
                                    NVL(c.total_cap_kg, 0)
                                    * NVL(fc.sellout_factor, 1.0)
                                    * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                                ) * 0.7
                                + NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.3
                            ) + 2
                        THEN GREATEST(
                            (
                                NVL(c.total_cap_kg, 0)
                                * NVL(fc.sellout_factor, 1.0)
                                * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                            ) * 0.7
                            + NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.3,
                            NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 1.05,
                            NVL(sf.high_peak_stock_flow_median_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 1.05
                        )
                        -- 情况2：factor 明显偏高，但只压“70/30超过高峰承接锚点”的门店；
                        WHEN NVL(sf.stock_flow_factor_raw, 1.0) > 1.15
                        AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0
                        -- factor侧结果明显高于近7天统计值，说明存在被factor放大的风险
                        AND (
                                NVL(c.total_cap_kg, 0)
                                * NVL(fc.sellout_factor, 1.0)
                                * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                            ) > NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 1.15
                        -- 当前70/30结果超过历史动态上限一定幅度，才认为被factor拉飞
                        AND (
                                (
                                    NVL(c.total_cap_kg, 0)
                                    * NVL(fc.sellout_factor, 1.0)
                                    * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                                ) * 0.7
                                + NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.3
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
                                * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                            ) * 0.7
                            + NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.3,
                            -- 压低目标：回到近7天高峰统计值附近，不用hist_dynamic_upper
                            GREATEST(
                                NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 1.05,
                                NVL(sf.high_peak_stock_flow_median_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0)* 1.10
                            )
                        )
                        -- 其他高峰门店保持原 70/30，不做偏高压低
                        ELSE
                            (
                                NVL(c.total_cap_kg, 0)
                                * NVL(fc.sellout_factor, 1.0)
                                * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                            ) * 0.7
                            + NVL(sf.stock_flow_stat_ref_kg, 0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.3
                    END
                -- 周三会员日：在普通低峰日公式基础上，整体开货量上浮10%
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'normal'
                 AND NVL(sf.week_day, '') IN ('周三', '星期三', 'Wednesday', 'WEDNESDAY', '3')
                 AND NVL(sf.stock_flow_stat_ref_kg, 0) > 0 THEN
                    (
                        NVL(c.total_cap_kg, 0)
                        * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0)
                        * 0.6 * NVL(fc.sellout_factor, 1.0)
                        + sf.stock_flow_stat_ref_kg * NVL(sf.dynamic_promo_factor, 1.0) * 0.4
                    ) * 1.1
                -- 普通日：直接使用 60% 当前修正预测 + 40% 近7天低峰库存流水均值
                ELSE
                    (
                        NVL(c.total_cap_kg, 0)
                        * NVL(fc.sellout_factor, 1.0)
                        * NVL(sf.stock_flow_factor, 1.0) * NVL(sf.dynamic_promo_factor, 1.0) * 0.6
                    + sf.stock_flow_stat_ref_kg * NVL(sf.dynamic_promo_factor, 1.0) * 0.4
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
        dynamic_promo_factor,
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


