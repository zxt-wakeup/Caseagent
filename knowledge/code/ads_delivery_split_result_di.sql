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

-- CREATE TABLE IF NOT EXISTS ads_delivery_split_result_di (
--     row_type STRING COMMENT '行类型：01_ratio_summary/02_forecast_detail',
--     pos_store_id STRING COMMENT 'pos门店编码',
--     store_code STRING COMMENT '门店编码',
--     stat_ds STRING COMMENT '统计日期yyyymmdd',
--     forecast_date STRING COMMENT '预测目标日期yyyymmdd',
--     peak_day_type STRING COMMENT '高低峰日类型：高峰日/低峰日',
--     is_peak_weekday BIGINT COMMENT '是否周五周六周日：1是0否',
--     is_holiday BIGINT COMMENT '是否节假日：1是0否',
--     is_peak_day BIGINT COMMENT '是否特殊高峰标签：1是0否',

--     day_forecast_table_qty DECIMAL(20,4) COMMENT 'day时段预测桌数',
--     night_forecast_table_qty DECIMAL(20,4) COMMENT 'night时段预测桌数',
--     first_forecast_table_qty DECIMAL(20,4) COMMENT 'first时段预测桌数',
--     second_forecast_table_qty DECIMAL(20,4) COMMENT 'second时段预测桌数',
--     total_forecast_table_qty DECIMAL(20,4) COMMENT '总预测桌数',

--     first_delivery_forecast_qty_ratio DECIMAL(20,4) COMMENT '1配比例',
--     second_delivery_forecast_qty_ratio DECIMAL(20,4) COMMENT '2配比例',

--     peak_day_first_avg_ratio DECIMAL(20,4) COMMENT '高峰日first平均占比',
--     peak_day_second_avg_ratio DECIMAL(20,4) COMMENT '高峰日second平均占比',
--     peak_day_night_avg_ratio DECIMAL(20,4) COMMENT '高峰日night平均占比',
--     low_day_first_avg_ratio DECIMAL(20,4) COMMENT '低峰日first平均占比',
--     low_day_second_avg_ratio DECIMAL(20,4) COMMENT '低峰日second平均占比',
--     low_day_night_avg_ratio DECIMAL(20,4) COMMENT '低峰日night平均占比',
--     peak_day_first_day_inner_avg_ratio DECIMAL(20,4) COMMENT '高峰日day内first平均占比',
--     peak_day_second_day_inner_avg_ratio DECIMAL(20,4) COMMENT '高峰日day内second平均占比',
--     low_day_first_day_inner_avg_ratio DECIMAL(20,4) COMMENT '低峰日day内first平均占比',
--     low_day_second_day_inner_avg_ratio DECIMAL(20,4) COMMENT '低峰日day内second平均占比'
-- )

-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='1配2配分配结果明细');

set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE argo_2.ads_delivery_split_result_di PARTITION (ds='${bizdate}')
WITH history_date_information AS (
    -- 历史日期属性：用于回看区间内的实际桌数高低峰判断
    SELECT
        calc_date,                                                          -- 计算日
        MAX(is_peak_weekday) AS is_peak_weekday,                            -- 是否周五/周六/周日：1是，0否
        MAX(is_holiday) AS is_holiday,                                      -- 是否节假日：1是，0否
        MAX(is_date_attribute) AS is_date_attribute                         -- 是否高峰标签：1是，0否
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS calc_date,
            IF(week_day IN ('星期五', '星期六', '星期日'), 1, 0) AS is_peak_weekday,
            IF(NVL(festival_holiday, '') <> '', 1, 0) AS is_holiday,
            IF(date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${history_offset_days}' AS INT), 'dd'), 1, 10), '-', '')
          AND ds <= '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${history_offset_days}' AS INT), 'dd'), 1, 10), '-', '')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    GROUP BY calc_date
),

org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

table_qty_by_period AS (
    -- 实际分时段桌数：按业务日口径
    -- first  = 8:00-16:59
    -- second = 17:00-21:59
    -- night  = 22:00-(次)07:59
    SELECT
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,              -- POS门店编码
        t_pos.store_code,                                                   -- 门店编码
        t_pos.busi_date,                                                    -- 业务日期
        CASE
            WHEN t_pos.time_region = '17:00-21:59' THEN 'second'
            WHEN t_pos.time_region = '22:00-(次)07:59' THEN 'night'
            ELSE 'first'
        END AS delivery_time_region,                                        -- 实际时段标识
        SUM(NVL(t_pos.busi_table_cou, 0)) AS real_qty                       -- 实际桌数
    FROM edw_prd.dwd_trd_pos_bill_di t_pos
    LEFT JOIN org_mapping m1
        ON t_pos.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON t_pos.store_code = m2.store_old_code
    WHERE t_pos.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${history_offset_days}' AS INT), 'dd'), 1, 10), '-', '')
      AND t_pos.ds <= '${bizdate}'
      AND t_pos.pay_status = 2
    GROUP BY
        NVL(m1.pos_store_id, m2.pos_store_id),
        t_pos.store_code,
        t_pos.busi_date,
        CASE
            WHEN t_pos.time_region = '17:00-21:59' THEN 'second'
            WHEN t_pos.time_region = '22:00-(次)07:59' THEN 'night'
            ELSE 'first'
        END
),

table_qty_pivot AS (
    -- 实际桌数按门店+营业日转宽表
    SELECT
        pos_store_id,                                                       -- POS门店编码
        MAX(store_code) AS store_code,                                      -- 门店编码
        busi_date,                                                          -- 营业日期
        TO_CHAR(busi_date, 'yyyymmdd') AS busi_date_ymd,                    -- 营业日期格式转yyyymmdd
        SUM(CASE WHEN delivery_time_region = 'first' THEN real_qty ELSE 0 END) AS first_table_qty,   -- first时段实际桌数
        SUM(CASE WHEN delivery_time_region = 'second' THEN real_qty ELSE 0 END) AS second_table_qty, -- second时段实际桌数
        SUM(CASE WHEN delivery_time_region = 'night' THEN real_qty ELSE 0 END) AS night_table_qty    -- night时段实际桌数
    FROM table_qty_by_period
    WHERE pos_store_id IS NOT NULL
    GROUP BY
        pos_store_id,
        busi_date
),

history_ratio_base AS (
    -- 回看区间内：门店 + 营业日 粒度的实际桌数和占比
    SELECT
        a.pos_store_id,
        a.store_code,
        a.busi_date,
        a.busi_date_ymd,

        NVL(t.is_peak_weekday, 0) AS is_peak_weekday,
        NVL(t.is_holiday, 0) AS is_holiday,
        NVL(t.is_date_attribute, 0) AS is_peak_day,

        CASE
            WHEN NVL(t.is_holiday, 0) = 1
              OR NVL(t.is_date_attribute, 0) = 1
            THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type,                                               -- 高低峰日类型

        NVL(a.first_table_qty, 0) AS first_table_qty,
        NVL(a.second_table_qty, 0) AS second_table_qty,
        NVL(a.night_table_qty, 0) AS night_table_qty,
        NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0) AS total_table_qty, -- 全天实际总桌数

        ROUND(
            CASE
                WHEN NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0) = 0 THEN 0
                ELSE NVL(a.first_table_qty, 0) / (NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0))
            END
        , 4) AS first_table_qty_ratio,                                      -- first时段占全天实际总桌数比例

        ROUND(
            CASE
                WHEN NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0) = 0 THEN 0
                ELSE NVL(a.second_table_qty, 0) / (NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0))
            END
        , 4) AS second_table_qty_ratio,                                     -- second时段占全天实际总桌数比例

        ROUND(
            CASE
                WHEN NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0) = 0 THEN 0
                ELSE NVL(a.night_table_qty, 0) / (NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) + NVL(a.night_table_qty, 0))
            END
        , 4) AS night_table_qty_ratio,                                      -- night时段占全天实际总桌数比例

        ROUND(
            CASE
                WHEN NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) = 0 THEN 0
                ELSE NVL(a.first_table_qty, 0) / (NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0))
            END
        , 4) AS first_day_inner_ratio,                                      -- first时段占day(first+second)内部比例

        ROUND(
            CASE
                WHEN NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0) = 0 THEN 0
                ELSE NVL(a.second_table_qty, 0) / (NVL(a.first_table_qty, 0) + NVL(a.second_table_qty, 0))
            END
        , 4) AS second_day_inner_ratio                                      -- second时段占day(first+second)内部比例
    FROM table_qty_pivot a
    LEFT JOIN history_date_information t
        ON a.busi_date_ymd = t.calc_date
),

history_ratio_avg AS (
    -- 当天 ${bizdate} 对应、过去一段时间内的高低峰平均占比
    SELECT
        pos_store_id,                                                       -- POS门店编码
        MAX(store_code) AS store_code,                                      -- 门店编码
        '${bizdate}' AS stat_ds,                                            -- 统计日期，即本次跑批日期

        ROUND(AVG(CASE WHEN peak_day_type = '高峰日' THEN first_table_qty_ratio END), 4) AS peak_day_first_avg_ratio,      -- 高峰日first时段平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '高峰日' THEN second_table_qty_ratio END), 4) AS peak_day_second_avg_ratio,    -- 高峰日second时段平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '高峰日' THEN night_table_qty_ratio END), 4) AS peak_day_night_avg_ratio,      -- 高峰日night时段平均占比

        ROUND(AVG(CASE WHEN peak_day_type = '低峰日' THEN first_table_qty_ratio END), 4) AS low_day_first_avg_ratio,       -- 低峰日first时段平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '低峰日' THEN second_table_qty_ratio END), 4) AS low_day_second_avg_ratio,     -- 低峰日second时段平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '低峰日' THEN night_table_qty_ratio END), 4) AS low_day_night_avg_ratio,       -- 低峰日night时段平均占比

        ROUND(AVG(CASE WHEN peak_day_type = '高峰日' THEN first_day_inner_ratio END), 4) AS peak_day_first_day_inner_avg_ratio,   -- 高峰日day内部first平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '高峰日' THEN second_day_inner_ratio END), 4) AS peak_day_second_day_inner_avg_ratio, -- 高峰日day内部second平均占比

        ROUND(AVG(CASE WHEN peak_day_type = '低峰日' THEN first_day_inner_ratio END), 4) AS low_day_first_day_inner_avg_ratio,    -- 低峰日day内部first平均占比
        ROUND(AVG(CASE WHEN peak_day_type = '低峰日' THEN second_day_inner_ratio END), 4) AS low_day_second_day_inner_avg_ratio   -- 低峰日day内部second平均占比
    FROM history_ratio_base
    GROUP BY pos_store_id
),

forecast_table AS (
    -- 预测表：只取当天版本
    SELECT
        a.store_code,                                                       -- 门店编码
        NVL(b.pos_store_id, c.pos_store_id) AS pos_store_id,                -- POS门店编码
        a.ds AS forecast_version_ds,                                        -- 预测版本分区日期
        a.forecast_date,                                                    -- 预测目标日期
        a.time_region,                                                      -- 预测时段：day/night
        a.forecast_qty                                                      -- 预测桌数
    FROM alg_prd.dwd_forecast_table_model_di a
    LEFT JOIN org_mapping b
        ON a.store_code = b.store_code
    LEFT JOIN org_mapping c
        ON a.store_code = c.store_old_code
    WHERE a.source = 'lgbm'
      AND a.ds = '${bizdate}'
),

forecast_day_night_pivot AS (
    -- 预测桌数按 门店 + 预测日期 聚合
    SELECT
        pos_store_id,                                                       -- POS门店编码
        MAX(store_code) AS store_code,                                      -- 门店编码
        forecast_date,                                                      -- 预测目标日期
        SUM(CASE WHEN time_region = 'day' THEN forecast_qty ELSE 0 END) AS day_forecast_table_qty,       -- day时段预测桌数
        SUM(CASE WHEN time_region = 'night' THEN forecast_qty ELSE 0 END) AS night_forecast_table_qty    -- night时段预测桌数
    FROM forecast_table
    WHERE pos_store_id IS NOT NULL
    GROUP BY
        pos_store_id,
        forecast_date
),

forecast_date_scope AS (
    -- 未来预测日期范围：用于补未来日期高低峰属性
    SELECT DISTINCT
        forecast_date                                                       -- 预测目标日期
    FROM forecast_day_night_pivot
),

forecast_date_information AS (
    -- 未来预测日期属性
    SELECT
        calc_date,
        MAX(is_peak_weekday) AS is_peak_weekday,
        MAX(is_holiday) AS is_holiday,
        MAX(is_date_attribute) AS is_date_attribute
    FROM (
        SELECT
            TO_CHAR(c.use_date, 'yyyymmdd') AS calc_date,
            IF(c.week_day IN ('星期五', '星期六', '星期日'), 1, 0) AS is_peak_weekday,
            IF(NVL(c.festival_holiday, '') <> '', 1, 0) AS is_holiday,
            IF(c.date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df c
        INNER JOIN forecast_date_scope f
            ON TO_CHAR(c.use_date, 'yyyymmdd') = f.forecast_date
        WHERE c.ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    ) t
    GROUP BY calc_date
),

forecast_with_day_type AS (
    -- 给每个预测日期补高低峰标签
    SELECT
        f.pos_store_id,                                                     -- POS门店编码
        f.store_code,                                                       -- 门店编码
        f.forecast_date,                                                    -- 预测目标日期
        f.day_forecast_table_qty,                                           -- day时段预测桌数
        f.night_forecast_table_qty,                                         -- night时段预测桌数

        NVL(d.is_peak_weekday, 0) AS is_peak_weekday,
        NVL(d.is_holiday, 0) AS is_holiday,
        NVL(d.is_date_attribute, 0) AS is_peak_day,

        CASE
            WHEN NVL(d.is_holiday, 0) = 1
              OR NVL(d.is_date_attribute, 0) = 1
            THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type                                                -- 高低峰日类型
    FROM forecast_day_night_pivot f
    LEFT JOIN forecast_date_information d
        ON f.forecast_date = d.calc_date
),

forecast_split_result AS (
    -- 用过去一段时间平均系数拆预测day区间桌数
    SELECT
        f.pos_store_id,                                                     -- POS门店编码
        f.store_code,                                                       -- 门店编码
        f.forecast_date,                                                    -- 预测目标日期
        f.is_peak_weekday,                                                  -- 是否周五/周六/周日
        f.is_holiday,                                                       -- 是否节假日
        f.is_peak_day,                                                      -- 是否特殊高峰标签
        f.peak_day_type,                                                    -- 高低峰日类型

        NVL(f.day_forecast_table_qty, 0) AS day_forecast_table_qty,         -- day时段预测桌数
        NVL(f.night_forecast_table_qty, 0) AS night_forecast_table_qty,     -- night时段预测桌数

        CASE
            WHEN f.peak_day_type = '高峰日'
            THEN ROUND(NVL(f.day_forecast_table_qty, 0) * NVL(r.peak_day_first_day_inner_avg_ratio, 0), 0)
            ELSE ROUND(NVL(f.day_forecast_table_qty, 0) * NVL(r.low_day_first_day_inner_avg_ratio, 0), 0)
        END AS first_forecast_table_qty,                                    -- 拆分后的first时段预测桌数

        CASE
            WHEN f.peak_day_type = '高峰日'
            THEN NVL(f.day_forecast_table_qty, 0)
                 - ROUND(NVL(f.day_forecast_table_qty, 0) * NVL(r.peak_day_first_day_inner_avg_ratio, 0), 0)
            ELSE NVL(f.day_forecast_table_qty, 0)
                 - ROUND(NVL(f.day_forecast_table_qty, 0) * NVL(r.low_day_first_day_inner_avg_ratio, 0), 0)
        END AS second_forecast_table_qty,                                   -- 拆分后的second时段预测桌数

        r.stat_ds,                                                          -- 统计日期
        r.peak_day_first_avg_ratio,                                         -- 高峰日first时段平均占比
        r.peak_day_second_avg_ratio,                                        -- 高峰日second时段平均占比
        r.peak_day_night_avg_ratio,                                         -- 高峰日night时段平均占比
        r.low_day_first_avg_ratio,                                          -- 低峰日first时段平均占比
        r.low_day_second_avg_ratio,                                         -- 低峰日second时段平均占比
        r.low_day_night_avg_ratio,                                          -- 低峰日night时段平均占比
        r.peak_day_first_day_inner_avg_ratio,                               -- 高峰日day内部first平均占比
        r.peak_day_second_day_inner_avg_ratio,                              -- 高峰日day内部second平均占比
        r.low_day_first_day_inner_avg_ratio,                                -- 低峰日day内部first平均占比
        r.low_day_second_day_inner_avg_ratio                                -- 低峰日day内部second平均占比
    FROM forecast_with_day_type f
    LEFT JOIN history_ratio_avg r
        ON f.pos_store_id = r.pos_store_id
),

forecast_split_result_with_ratio AS (
    -- 计算预测结果比例，并叠加修正系数
    SELECT
        pos_store_id,                                                       -- POS门店编码
        store_code,                                                         -- 门店编码
        forecast_date,                                                      -- 预测目标日期
        is_peak_weekday,                                                    -- 是否周五/周六/周日
        is_holiday,                                                         -- 是否节假日
        is_peak_day,                                                        -- 是否特殊高峰标签
        peak_day_type,                                                      -- 高低峰日类型
        day_forecast_table_qty,                                             -- day时段预测桌数
        night_forecast_table_qty,                                           -- night时段预测桌数
        first_forecast_table_qty,                                           -- first时段预测桌数
        second_forecast_table_qty,                                          -- second时段预测桌数
        first_forecast_table_qty + second_forecast_table_qty + night_forecast_table_qty AS total_forecast_table_qty, -- 预测总桌数

        ROUND(
            CASE
                WHEN first_forecast_table_qty + second_forecast_table_qty + night_forecast_table_qty = 0 THEN 0
                ELSE first_forecast_table_qty / (first_forecast_table_qty + second_forecast_table_qty + night_forecast_table_qty)
            END + 0.1
        , 4) AS first_forecast_table_qty_ratio,                             -- first时段预测桌数占总预测比例（加0.1修正系数）

        ROUND(
            CASE
                WHEN first_forecast_table_qty + second_forecast_table_qty + night_forecast_table_qty = 0 THEN 0
                ELSE (second_forecast_table_qty + night_forecast_table_qty) / (first_forecast_table_qty + second_forecast_table_qty + night_forecast_table_qty)
            END - 0.1
        , 4) AS second_night_forecast_table_qty_ratio,                      -- second+night预测桌数占总预测比例（减0.1修正系数）

        stat_ds,                                                            -- 统计日期
        peak_day_first_avg_ratio,                                           -- 高峰日first时段平均占比
        peak_day_second_avg_ratio,                                          -- 高峰日second时段平均占比
        peak_day_night_avg_ratio,                                           -- 高峰日night时段平均占比
        low_day_first_avg_ratio,                                            -- 低峰日first时段平均占比
        low_day_second_avg_ratio,                                           -- 低峰日second时段平均占比
        low_day_night_avg_ratio,                                            -- 低峰日night时段平均占比
        peak_day_first_day_inner_avg_ratio,                                 -- 高峰日day内部first平均占比
        peak_day_second_day_inner_avg_ratio,                                -- 高峰日day内部second平均占比
        low_day_first_day_inner_avg_ratio,                                  -- 低峰日day内部first平均占比
        low_day_second_day_inner_avg_ratio                                  -- 低峰日day内部second平均占比
    FROM forecast_split_result
),

final_result AS (
    -- 第一部分：当天stat_ds对应的过去一段时间平均占比
    SELECT
        '01_ratio_summary' AS row_type,                                     -- 行类型：平均占比汇总
        pos_store_id,                                                       -- POS门店编码
        store_code,                                                         -- 门店编码
        stat_ds,                                                            -- 统计日期
        CAST(NULL AS STRING) AS forecast_date,                              -- 预测目标日期
        CAST(NULL AS STRING) AS peak_day_type,                              -- 高低峰日类型
        CAST(NULL AS INT) AS is_peak_weekday,                               -- 是否周五/周六/周日
        CAST(NULL AS INT) AS is_holiday,                                    -- 是否节假日
        CAST(NULL AS INT) AS is_peak_day,                                   -- 是否特殊高峰标签
        CAST(NULL AS DECIMAL(20,4)) AS day_forecast_table_qty,              -- day时段预测桌数
        CAST(NULL AS DECIMAL(20,4)) AS night_forecast_table_qty,            -- night时段预测桌数
        CAST(NULL AS DECIMAL(20,4)) AS first_forecast_table_qty,            -- first时段预测桌数
        CAST(NULL AS DECIMAL(20,4)) AS second_forecast_table_qty,           -- second时段预测桌数
        CAST(NULL AS DECIMAL(20,4)) AS total_forecast_table_qty,            -- 预测总桌数
        CAST(NULL AS DECIMAL(20,4)) AS first_delivery_forecast_qty_ratio,   -- 1配比例（含修正系数）
        CAST(NULL AS DECIMAL(20,4)) AS second_delivery_forecast_qty_ratio,  -- 2配比例（含修正系数）

        peak_day_first_avg_ratio,                                           -- 高峰日first时段平均占比
        peak_day_second_avg_ratio,                                          -- 高峰日second时段平均占比
        peak_day_night_avg_ratio,                                           -- 高峰日night时段平均占比
        low_day_first_avg_ratio,                                            -- 低峰日first时段平均占比
        low_day_second_avg_ratio,                                           -- 低峰日second时段平均占比
        low_day_night_avg_ratio,                                            -- 低峰日night时段平均占比
        peak_day_first_day_inner_avg_ratio,                                 -- 高峰日day内部first平均占比
        peak_day_second_day_inner_avg_ratio,                                -- 高峰日day内部second平均占比
        low_day_first_day_inner_avg_ratio,                                  -- 低峰日day内部first平均占比
        low_day_second_day_inner_avg_ratio                                  -- 低峰日day内部second平均占比
    FROM history_ratio_avg

    UNION ALL

    -- 第二部分：预测日期 + 拆分结果
    SELECT
        '02_forecast_detail' AS row_type,                                   -- 行类型：预测拆分明细
        pos_store_id,                                                       -- POS门店编码
        store_code,                                                         -- 门店编码
        stat_ds,                                                            -- 统计日期
        forecast_date,                                                      -- 预测目标日期
        peak_day_type,                                                      -- 高低峰日类型
        is_peak_weekday,                                                    -- 是否周五/周六/周日
        is_holiday,                                                         -- 是否节假日
        is_peak_day,                                                        -- 是否特殊高峰标签
        CAST(day_forecast_table_qty AS DECIMAL(20,4)) AS day_forecast_table_qty,                             -- day时段预测桌数
        CAST(night_forecast_table_qty AS DECIMAL(20,4)) AS night_forecast_table_qty,                         -- night时段预测桌数
        CAST(first_forecast_table_qty AS DECIMAL(20,4)) AS first_forecast_table_qty,                         -- first时段预测桌数
        CAST(second_forecast_table_qty AS DECIMAL(20,4)) AS second_forecast_table_qty,                       -- second时段预测桌数
        CAST(total_forecast_table_qty AS DECIMAL(20,4)) AS total_forecast_table_qty,                         -- 预测总桌数
        CAST(first_forecast_table_qty_ratio AS DECIMAL(20,4)) AS first_delivery_forecast_qty_ratio,          -- 1配比例（+0.1修正）
        CAST(second_night_forecast_table_qty_ratio AS DECIMAL(20,4)) AS second_delivery_forecast_qty_ratio,  -- 2配比例（-0.1修正）

        peak_day_first_avg_ratio,                                           -- 高峰日first时段平均占比
        peak_day_second_avg_ratio,                                          -- 高峰日second时段平均占比
        peak_day_night_avg_ratio,                                           -- 高峰日night时段平均占比
        low_day_first_avg_ratio,                                            -- 低峰日first时段平均占比
        low_day_second_avg_ratio,                                           -- 低峰日second时段平均占比
        low_day_night_avg_ratio,                                            -- 低峰日night时段平均占比
        peak_day_first_day_inner_avg_ratio,                                 -- 高峰日day内部first平均占比
        peak_day_second_day_inner_avg_ratio,                                -- 高峰日day内部second平均占比
        low_day_first_day_inner_avg_ratio,                                  -- 低峰日day内部first平均占比
        low_day_second_day_inner_avg_ratio                                  -- 低峰日day内部second平均占比
    FROM forecast_split_result_with_ratio
)

SELECT *
FROM final_result
ORDER BY
    pos_store_id,
    row_type,
    forecast_date
;