--odps sql 
--********************************************************************--
--创建时间:2026-03-23 20:38:57
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- drop table if EXISTS alg_prd.dwd_forecast_package_model_new_revise_di;
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_package_model_new_revise_di(
-- 	store_code STRING,
-- 	 package_dish_code STRING,
-- 	 adb_time STRING,
-- 	 forecast_qty STRING,
-- 	 is_available_today INT,
-- 	 `source` STRING) PARTITIONED BY (ds STRING)
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='套餐数据修正');

---
set odps.sql.type.system.odps2 = true;
---

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_package_model_new_revise_di PARTITION(ds=${bizdate})

WITH forecast AS (
    -- 套餐预测（已是套餐粒度）
    SELECT
        store_code,
        package_dish_code,
       TO_DATE(adb_time,'YYYYMMDD') as adb_time,
        pred_pos_cnt,
        ds,
        weekday(TO_DATE(adb_time,'YYYYMMDD')) + 1 as day_of_week
    FROM alg_prd.dwd_forecast_package_model_new_hzy_di
    WHERE ds = ${bizdate}
),

coupon_raw AS (
    -- 优惠券限制：一个套餐可能对应多张券
    SELECT
        store_code,
        dish_code AS package_dish_code,
        IF(sold_start_time < use_start_date, sold_start_time, use_start_date) AS sold_start_time,
        IF(sold_ent_time > use_end_date, sold_ent_time, use_end_date) AS sold_ent_time,
        days_of_week,
        date_list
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
                f.adb_time >= c.sold_start_time
                AND f.adb_time <= c.sold_ent_time
                AND (
                    c.days_of_week IS NULL
                    OR c.days_of_week = ''
                    OR instr(
                        concat(',', c.days_of_week, ','),
                        concat(',', cast(f.day_of_week as string), ',')
                    ) = 0
                )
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
        END AS coupon_available_flag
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
    GROUP BY package_dish_code
),

mark_rate AS (
    -- 是否营销品标识，不干预默认为1
    SELECT
        package_dish_code,
        median(adjust_factor) AS adjust_factor
    FROM (
        SELECT
            package_dish_code,
            nvl(median(adjust_factor), 1) AS adjust_factor
        FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
        WHERE ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
        GROUP BY package_dish_code

        UNION

        SELECT
            package_dish_code,
            1 AS adjust_factor
        FROM unique_task
        WHERE package_dish_code NOT IN (
            SELECT package_dish_code
            FROM alg_prd.dwd_forecast_package_marketing_info_hzy_di
            WHERE ds = MAX_PT('alg_prd.dwd_forecast_package_marketing_info_hzy_di')
        )
    ) t
    GROUP BY package_dish_code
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
    replace(substr(f.adb_time, 1, 10), '-', '') AS adb_time,
    CASE
        WHEN COALESCE(a.is_available_today, 1) = 1
        THEN f.pred_pos_cnt * nvl(m.adjust_factor, 1)
        ELSE 0
    END AS pred_pos_cnt,
    COALESCE(a.is_available_today, 1) AS is_available_today,
    '' as source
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

---
-- SELECT
--   store_code,
--   package_dish_code,
--   adb_time,
--   forecast_qty,
--   is_available_today,
--   source,
--   ds
--  FROM alg_prd.dwd_forecast_package_model_new_revise_di
--  WHERE ds = '20260322';