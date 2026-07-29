set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

WITH actual_sales_data AS (
 SELECT
    a.store_code,
    a.dish_unicode,
    a.ds,
    a.dish_code,
    SUM(
        NVL(b.pay_quantity, 0)
      + NVL(b.free_quantity, 0)
      + NVL(b.gift_quantity, 0)
    ) AS sale_quantity
FROM (
    SELECT
        store_code,
        dish_unicode,
        mdm_dish_id,
        dish_code,
        ds
    FROM cmdm.dim_itm_dish a
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds >= '20260101'
      AND EXISTS (
          SELECT 1
          FROM alg_prd.dwd_dish_new_df n
          WHERE n.ds >= '20260101'
            AND n.store_code = a.store_code
            AND n.dish_unicode = a.dish_unicode
            -- 如果新品表 ds 也要和维表 ds 对齐，可打开下面这一行
            AND n.ds = a.ds
      )
) a
LEFT JOIN (
    SELECT
        dish_connect_stan_id,
        ds,
        CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
        CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
        CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
    FROM edw_prd.dws_trd_dish_sale_shop_di
    WHERE ds >= '20260101'
    GROUP BY dish_connect_stan_id, ds
) b
    ON a.ds = b.ds
   AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY
    a.store_code,
    a.dish_unicode,
    a.dish_code,
    a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260101'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''  and a.ds>=20260528
      AND s.forecast_qty IS NOT NULL   -- 新品与非新品
),

metrics AS (
    SELECT
    target_ds,
        SUM(ABS(sale_quantity - NVL(forecast_qty, 0))) / SUM(sale_quantity) AS forecast_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS forecast_badcase_rate,

        SUM(
            IF(
                NVL(forecast_qty, 0) > sale_quantity,
                NVL(forecast_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS forecast_positive_deviation,

        SUM(
            IF(
                NVL(forecast_qty, 0) < sale_quantity,
                sale_quantity - NVL(forecast_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS forecast_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(forecast_qty) AS sum_for_qty

    FROM base
    WHERE target_ds >= '20260510' 
    GROUP BY target_ds
)

SELECT
target_ds,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
ORDER BY target_ds DESC ;


----
SELECT
  range_type,
  range_date,
  range_value,
  channel,
  etl_time,
  update_status,
  activity_name,
  activity_org,
  activity_type,
  activity_detail,
  store_code,
  pos_store_id,
  store_name,
  country_name,
  province_name,
  city_name,
  store_nickname,
  store_no,
  store_city_name,
  template_id,
  template_type,
  effective_start_date,
  effective_end_date,
  is_in_coupon_valid_period,
  package_dish_code,
  package_dish_name,
  package_relate_id,
  sell_price,
  origin_price,
  coupon_num,
  pos_actual_bill_money,
  pos_origin_bill_money,
  hx_mbr_num,
  hx_pos_num,
  hx_new_mbr,
  ch_person_num_30days,
  ch_person_num_30_90days,
  ch_person_num_90_180days,
  ch_person_num_180days,
  ds
 FROM argo_2.ads_mbr_tripartite_coupon_activity_df
 WHERE ds = '20260629';



 ---
 set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;
CREATE TABLE IF NOT EXISTS uat.yunying_linshi_0630a LIFECYCLE 30 AS
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND (
                 ds BETWEEN '20240601' AND '20240930'
              OR ds BETWEEN '20250601' AND '20250930'
              OR ds BETWEEN '20260601' AND '20260930'
          )
          AND pos_store_id IN (
              SELECT pos_store_id
              FROM cmdm.dim_pub_store_basic
              WHERE ds = '20260629'
                AND city_name IN ('北京市','深圳市')
          )
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE (
                 ds BETWEEN '20240601' AND '20240930'
              OR ds BETWEEN '20250601' AND '20250930'
              OR ds BETWEEN '20260601' AND '20260930'
        )
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE (
             ds BETWEEN '20240530' AND '20240928'
          OR ds BETWEEN '20250530' AND '20250928'
          OR ds BETWEEN '20260530' AND '20260928'
    )
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
)

SELECT *
FROM base;
;
SELECT
  store_code
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20260629' and city_name in ('北京市','深圳市');


 ---
 SELECT * from  uat.yunying_linshi_0630a;


 ---
set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

CREATE TABLE IF NOT EXISTS alg_prd_dev.yunying_linshi_0701a LIFECYCLE 30 AS
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260510'
          AND pos_store_id IN (
              SELECT pos_store_id
              FROM cmdm.dim_pub_store_basic
              WHERE ds = '20260629'
                -- AND city_name IN ('北京市','深圳市')
          )
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260510'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260508'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
)

SELECT *
FROM base
;



----
---
---
set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

drop TABLE if exists uat.yunying_linshi_0702a;
---
set odps.sql.select.output.showcolumntype=true;
drop TABLE if exists uat.yunying_linshi_0702a;
CREATE TABLE IF NOT EXISTS uat.yunying_linshi_0702a LIFECYCLE 30 AS
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds BETWEEN '20250618' AND '20250709'
          AND pos_store_id IN (
              SELECT pos_store_id
              FROM cmdm.dim_pub_store_basic
              WHERE ds = '20260629'
                AND city_name IN ('北京市','深圳市')
          )
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds BETWEEN '20250618' AND '20250709'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds BETWEEN '20250616' AND '20250707'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

dish_map AS (
    SELECT
        store_code,
        dish_unicode,
        MAX(dish_code) AS dish_code,
        MAX(dish_name) AS dish_name
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds = '20260629'
    GROUP BY
        store_code,
        dish_unicode
),

store_map AS (
    SELECT
        store_code,
        MAX(store_name) AS store_name,
        MAX(city_name) AS city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds = '20260629'
    GROUP BY store_code
),

base_old AS (
    SELECT
        a.ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty,
        'history_eval' AS data_type
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
),

future_pred AS (
    SELECT
        p.forecast_date AS ds,
        p.store_code,
        p.dish_unicode,
        dm.dish_code,
        CAST(NULL AS BIGINT) AS sale_quantity,
        p.source AS source2,
        MAX(p.forecast_qty) AS forecast_qty,
        'future_pred' AS data_type
    FROM alg_prd.dws_forecast_dish_sale_result_di p
    LEFT JOIN dish_map dm
        ON p.store_code = dm.store_code
       AND p.dish_unicode = dm.dish_unicode
    WHERE p.ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
      AND p.dish_unicode IS NOT NULL
      AND p.dish_unicode != ''
      AND p.forecast_qty IS NOT NULL
    GROUP BY
        p.forecast_date,
        p.store_code,
        p.dish_unicode,
        dm.dish_code,
        p.source
),

base_union AS (
    SELECT * FROM base_old
    UNION ALL
    SELECT * FROM future_pred
)

SELECT
    b.ds,
    b.store_code,
    sm.store_name,
    sm.city_name,
    b.dish_unicode,
    COALESCE(b.dish_code, dm.dish_code) AS dish_code,
    dm.dish_name,
    b.sale_quantity,
    b.source2,
    b.forecast_qty,
    b.data_type
FROM base_union b
LEFT JOIN dish_map dm
    ON b.store_code = dm.store_code
   AND b.dish_unicode = dm.dish_unicode
LEFT JOIN store_map sm
    ON b.store_code = sm.store_code
where city_name IN ('北京市','深圳市')
;

--
SELECT * from uat.yunying_linshi_0702a 
order by ds DESC  ;


----
set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;
CREATE TABLE IF NOT EXISTS uat.yunying_linshi_0714a LIFECYCLE 30 AS
WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >=20260629
          AND pos_store_id IN (
              SELECT pos_store_id
              FROM cmdm.dim_pub_store_basic
              WHERE ds = '20260629'
                AND city_name IN ('北京市','深圳市')
          )
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >=20260629
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260627'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
)

SELECT *
FROM base;