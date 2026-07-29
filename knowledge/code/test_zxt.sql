
---
set odps.sql.type.system.odps2 = true;
---
INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_package_model_new_hzy_revise_test_di PARTITION(ds=${bizdate})

WITH forecast AS (
    -- 套餐预测
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        cast(adb_time as datetime) as adb_time,   -- datetime格式
        forecast_qty,
        calc_log,
        version,
        ds,
        source,
        weekday(cast(adb_time as datetime)) + 1 as day_of_week   -- 周一=1，周日=7
    FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di
    WHERE ds = ${bizdate}
      AND source = 'lgbm2'
),

coupon_raw AS (
    -- 优惠券限制：一个套餐可能对应多张券
    -- 修改点：将 holidays 对应节日日期拼接到 date_list 后面
    -- 当前 holidays 实际值主要为：劳动节、清明、\N
    SELECT
        store_code,
        dish_code AS package_dish_code,
        IF(sold_start_time < use_start_date, sold_start_time, use_start_date) AS sold_start_time,  -- datetime格式
        IF(sold_ent_time > use_end_date, sold_ent_time, use_end_date) AS sold_ent_time,
        days_of_week,   -- 周几不能核销，例如 '6,7'

        CASE
            WHEN holidays = '劳动' THEN
                CASE
                    WHEN date_list IS NULL OR trim(date_list) = '' OR date_list = '\\N'
                    THEN '"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"'
                    ELSE concat(date_list, ',"2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05"')
                END

            WHEN holidays = '清明' THEN
                CASE
                    WHEN date_list IS NULL OR trim(date_list) = '' OR date_list = '\\N'
                    THEN '"2026-04-04","2026-04-05","2026-04-06"'
                    ELSE concat(date_list, ',"2026-04-04","2026-04-05","2026-04-06"')
                END

            ELSE date_list
        END AS date_list

    FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    WHERE ds = ${bizdate}
      AND template_type = '兑换券'
      AND dish_code IS NOT NULL
),

coupon_judge AS (
    -- 对每张券判断：当天是否可用
    SELECT
        f.store_code,
        f.package_dish_code,
        f.adb_time,
        c.sold_start_time,
        c.sold_ent_time,
        c.days_of_week,
        c.date_list,
        CASE
            WHEN c.package_dish_code IS NULL THEN 1
            WHEN
                -- 1) 在可用时间范围内
                f.adb_time >= c.sold_start_time
                AND f.adb_time <= c.sold_ent_time

                -- 2) 不在周几禁用列表中（days_of_week 口径：周一=1，周日=7）
                AND (
                    c.days_of_week IS NULL
                    OR c.days_of_week = ''
                    OR instr(
                        concat(',', c.days_of_week, ','),
                        concat(',', cast(f.day_of_week as string), ',')
                    ) = 0
                )

                -- 3) 不在指定禁用日期中
                -- date_list 已额外拼接 holidays 对应的节日日期
                AND (
                    c.date_list IS NULL
                    OR c.date_list = ''
                    OR instr(
                        c.date_list,
                        concat('"', to_char(f.adb_time, 'yyyy-mm-dd'), '"')
                    ) = 0
                )
            THEN 1
            ELSE 0
        END AS coupon_available_flag,

        CASE
            WHEN c.package_dish_code IS NULL THEN 0
            WHEN f.adb_time < c.sold_start_time
              OR f.adb_time > c.sold_ent_time
            THEN 1
            ELSE 0
        END AS time_limit_flag,

        -- 2) 是否命中周几限制
        CASE
            WHEN c.package_dish_code IS NULL THEN 0
            WHEN c.days_of_week IS NOT NULL
             AND c.days_of_week <> ''
             AND instr(
                    concat(',', c.days_of_week, ','),
                    concat(',', cast(f.day_of_week as string), ',')
                 ) > 0
            THEN 1
            ELSE 0
        END AS dow_limit_flag,

        -- 3) 是否命中日期限制
        CASE
            WHEN c.package_dish_code IS NULL THEN 0
            WHEN c.date_list IS NOT NULL
             AND c.date_list <> ''
             AND instr(
                    c.date_list,
                    concat('"', to_char(f.adb_time, 'yyyy-mm-dd'), '"')
                 ) > 0
            THEN 1
            ELSE 0
        END AS date_limit_flag
    FROM forecast f
    LEFT JOIN coupon_raw c
      ON f.store_code = c.store_code
     AND f.package_dish_code = c.package_dish_code
),

package_day_availability AS (
    -- 同一店+套餐+日期，只要有任意一张券可用，则当天可用
    SELECT
        store_code,
        package_dish_code,
        adb_time,
        MAX(coupon_available_flag) AS is_available_today
    FROM coupon_judge
    GROUP BY
        store_code,
        package_dish_code,
        adb_time
),

unique_task AS (
    SELECT
        package_dish_code
    FROM forecast 
    GROUP BY
        package_dish_code
),

mark_rate AS (
    --- 是否营销品标识 不干预默认为一
    SELECT
        package_dish_code,
        median(adjust_factor) AS adjust_factor
    FROM (
        SELECT
            package_dish_code,
            nvl(MEDIAN(adjust_factor), 1) AS adjust_factor
        FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
        WHERE ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
        GROUP BY
            package_dish_code

        UNION 

        SELECT
            package_dish_code,
            1 AS adjust_factor
        FROM unique_task 
        WHERE package_dish_code NOT IN (
            SELECT
                package_dish_code
            FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
            WHERE ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
        )
    )
    GROUP BY
        package_dish_code
),

store_code_trans AS (
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
)

SELECT
    COALESCE(s.store_old_code, f.store_code) AS store_code,
    f.package_dish_code,
    f.dish_unicode,
    replace(substr(f.adb_time, 1, 10), '-', '') AS adb_time,
    CASE
        WHEN COALESCE(a.is_available_today, 1) = 1 THEN f.forecast_qty * nvl(m.adjust_factor, 1)
        ELSE 0
    END AS forecast_qty,
    COALESCE(a.is_available_today, 1) AS is_available_today,
    f.source
FROM forecast f
LEFT JOIN package_day_availability a
  ON f.store_code = a.store_code
 AND f.package_dish_code = a.package_dish_code
 AND f.adb_time = a.adb_time
LEFT JOIN mark_rate m
  ON f.package_dish_code = m.package_dish_code
LEFT JOIN store_code_trans s
  ON f.store_code = s.store_new_code
;
