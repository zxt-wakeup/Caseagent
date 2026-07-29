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
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260101'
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
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL  
    --   and s.source2!='dish_new_v2'  -- 新品与非新品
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
    WHERE target_ds >= '20260620' 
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
ORDER BY target_ds DESC;


-- 看下预测值
SELECT
    ds,
    forecast_date AS target_ds,
    COUNT(1),
    sum(forecast_qty)
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '20260604'
GROUP BY
    ds,
    forecast_date;

----
-- 看下预测值
SELECT
    ds,
    forecast_date AS target_ds,
    COUNT(1),
    sum(forecast_qty)
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '20260630'
GROUP BY
    ds,
    forecast_date;

----
SELECT
    ds,
    forecast_date AS target_ds,
    COUNT(1),
    sum(forecast_qty)
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '20260623'
GROUP BY
    ds,
    forecast_date;



----  对比旧版本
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
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260501'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260501'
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

new_forecast AS (
    SELECT
        anchor_ds,
        target_ds,
        store_code,
        dish_unicode,
        model_pred AS new_for_qty,
        type
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds >= '20260501'
      AND ds = anchor_ds
      AND target_ds = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(anchor_ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
),

old_table_forecast AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        MAX(forecast_qty) AS old_for_qty,
        source
    FROM alg_prd.dwd_forecast_dish_sale_model_di
    WHERE ds >= '20260501'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          ) and source = 'lgbm_stats'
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
        n.new_for_qty,
        o.old_for_qty,
        o.source,
        n.type
    FROM actual_sales_data a
    INNER JOIN new_forecast n
        ON a.store_code = n.store_code
       AND a.dish_unicode = n.dish_unicode
       AND a.ds = n.target_ds
    INNER  JOIN old_table_forecast  o
        ON a.store_code = o.store_code
       AND a.dish_unicode = o.dish_unicode
       AND a.ds = o.target_ds
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL and o.old_for_qty is not NULL and n.new_for_qty is not NULL 
      AND a.dish_unicode != ''
),

metrics AS (
    SELECT
    target_ds,
        SUM(ABS(sale_quantity - NVL(new_for_qty, 0))) / SUM(sale_quantity) AS new_comprehensive_deviation,

        SUM(ABS(sale_quantity - NVL(0.5 * (new_for_qty + old_for_qty), 0))) / SUM(sale_quantity) AS concat_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(new_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(new_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS new_badcase_rate,

        SUM(
            IF(
                NVL(new_for_qty, 0) > sale_quantity,
                NVL(new_for_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS new_positive_deviation,

        SUM(
            IF(
                NVL(new_for_qty, 0) < sale_quantity,
                sale_quantity - NVL(new_for_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS new_negative_deviation,

        SUM(ABS(sale_quantity - NVL(old_for_qty, 0))) / SUM(sale_quantity) AS old_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(old_for_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS old_badcase_rate,

        SUM(
            IF(
                NVL(old_for_qty, 0) > sale_quantity,
                NVL(old_for_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS old_positive_deviation,

        SUM(
            IF(
                NVL(old_for_qty, 0) < sale_quantity,
                sale_quantity - NVL(old_for_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS old_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(old_for_qty) AS old_pre_sum,
        SUM(new_for_qty) AS sum_for_qty,
        SUM(IF(old_for_qty IS NOT NULL, 1, 0)) AS old_hit_cnt

    FROM base
    WHERE target_ds >= '20260510'
    --  and dish_code IN (
    --       '90008488', '90008483', '90004338', '90007439', '90007440', 
    --       '90007441', '90007443', '90007444', '90007236', '90004294', 
    --       '90006683', '90001873', '90004661', '90008442', '90009271', 
    --       '90008487', '90008060', '90008544', '90008549', '90008550', 
    --       '90008547', '90008546', '90008545', '90008577', '90008576', 
    --       '90007424', '90008018', '90005933', '90007856', '90008953', 
    --       '90002014', '90002013', '90001866', '90007851', '90001872', 
    --       '90001871', '90006680', '90001874', '90006681', '90006682', 
    --       '90006841', '90006694', '90001870', '90001868', '70001216', 
    --       '90001875', '90005932', '90005520', '90007804', '90004292', 
    --       '90006679', '90004293', '90004496', '90006176', '90004875', 
    --       '90004499', '90004500', '90004795', '90004495', '90004497', 
    --       '90007409', '90009272', '90005387'
    --   ) 
    GROUP BY
        target_ds
)

SELECT
    target_ds,
    ROUND(new_comprehensive_deviation, 4) AS new_comprehensive_deviation,
    ROUND(concat_comprehensive_deviation, 4) AS concat_comprehensive_deviation,
    ROUND(new_badcase_rate, 4) AS new_badcase_rate,
    ROUND(new_positive_deviation, 4) AS new_positive_deviation,
    ROUND(new_negative_deviation, 4) AS new_negative_deviation,

    ROUND(old_comprehensive_deviation, 4) AS old_comprehensive_deviation,
    ROUND(old_badcase_rate, 4) AS old_badcase_rate,
    ROUND(old_positive_deviation, 4) AS old_positive_deviation,
    ROUND(old_negative_deviation, 4) AS old_negative_deviation,

    ROUND(old_comprehensive_deviation - new_comprehensive_deviation, 4) AS comprehensive_deviation_improve_abs,
    ROUND(old_badcase_rate - new_badcase_rate, 4) AS badcase_rate_improve_abs,

    cnt,
    total_sale_quantity,
    old_pre_sum,
    sum_for_qty,
    old_hit_cnt

FROM metrics
ORDER BY
    target_ds desc;



---
create table uat.dwd_forecast_dish_feature_newa_di_0605 as 
SELECT
  store_code,
  area_city_id,
  area_level,
  pro_id,
  mj,
  dish_type_children_code,
  day_of_week,
  bizdate,
  day_weather_code,
  day_air_temperature,
  night_weather_code,
  night_air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights,
  dish_unicode,
  sale_quantity,
  revise_quantity,
  baseline_forecast_qty,
  dish_type_parent_code,
  dish_price,
  dish_type,
  dish_code
 FROM argo_2.dwd_forecast_dish_feature_newa_di
 WHERE ds = '20260604';


 --- 未来预测
SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260624' GROUP BY forecast_date;
--
SELECT
  forecast_date,SUM(forecast_qty)
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260610' GROUP BY forecast_date;
 ---
 SELECT *
FROM argo_2_dev.ads_mbr_tripartite_coupon_activity_df
WHERE ds = '20260614' ;


--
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
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20250501'
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20250501'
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
    WHERE ds >= '20250501'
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
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL 
    --    and s.source2!='dish_new_v2'  -- 新品与非新品
),

metrics AS (
    SELECT
    -- target_ds,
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
    -- WHERE target_ds >= '20260510' 
    WHERE 
    -- (target_ds >= '20260618' and target_ds<='20260622' and target_ds!='20260619')
    --     or 
    -- (target_ds >= '20250530' and target_ds<='20250603' and target_ds!='20250531')
    target_ds>='20260620'
    -- GROUP BY target_ds
      

)

SELECT
-- target_ds,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
-- ORDER BY  target_ds desc
;


---
SELECT
    ds,
    forecast_date AS target_ds,
    COUNT(1),
    sum(forecast_qty)
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '20260623' and 
                    dish_code IN (
                            '90008488', '90008483', '90004338', '90007439', '90007440', 
                            '90007441', '90007443', '90007444', '90007236', '90004294', 
                            '90006683', '90001873', '90004661', '90008442', '90009271', 
                            '90008487', '90008060', '90008544', '90008549', '90008550', 
                            '90008547', '90008546', '90008545', '90008577', '90008576', 
                            '90007424', '90008018', '90005933', '90007856', '90008953', 
                            '90002014', '90002013', '90001866', '90007851', '90001872', 
                            '90001871', '90006680', '90001874', '90006681', '90006682', 
                            '90006841', '90006694', '90001870', '90001868', '70001216', 
                            '90001875', '90005932', '90005520', '90007804', '90004292', 
                            '90006679', '90004293', '90004496', '90006176', '90004875', 
                            '90004499', '90004500', '90004795', '90004495', '90004497', 
                            '90007409', '90009272', '90005387'
                        ) 
GROUP BY     ds,
    forecast_date;


---  大区 偏差统计
set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

WITH actual_sales_data AS (
    SELECT
        a.pos_store_id,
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
            pos_store_id,
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260101'
          AND pos_store_id IS NOT NULL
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
        GROUP BY
            dish_connect_stan_id,
            ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.pos_store_id,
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

store_region AS (
    SELECT
        pos_store_id,
        manager_region_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds = '20260705'
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.pos_store_id,
        a.store_code,
        NVL(r.manager_region_name, '未知大区') AS manager_region_name,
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
    LEFT JOIN store_region r
        ON a.pos_store_id = r.pos_store_id
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
),

metrics AS (
    SELECT
        target_ds,
        manager_region_name,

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
        COUNT(DISTINCT pos_store_id) AS store_cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(forecast_qty) AS sum_for_qty

    FROM base
    WHERE target_ds >= '20260501'
    GROUP BY
        target_ds,
        manager_region_name
)

SELECT
    target_ds,
    manager_region_name,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    store_cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
ORDER BY
    target_ds DESC,
    forecast_comprehensive_deviation DESC;


---
SELECT
  pos_store_id,manager_region_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20260705';

 ---
 set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

WITH actual_sales_data AS (
    SELECT
        a.pos_store_id,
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
            pos_store_id,
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260101'
          AND pos_store_id IS NOT NULL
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
        GROUP BY
            dish_connect_stan_id,
            ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY
        a.pos_store_id,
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

store_region AS (
    SELECT
        pos_store_id,
        store_name,
        manager_region_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds = '20260705'
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.pos_store_id,
        a.store_code,
        NVL(r.store_name, '') AS store_name,
        NVL(r.manager_region_name, '未知大区') AS manager_region_name,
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
    LEFT JOIN store_region r
        ON a.pos_store_id = r.pos_store_id
    WHERE a.sale_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL
),

metrics AS (
    SELECT
        target_ds,
        manager_region_name,
        pos_store_id,
        store_code,
        store_name,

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

        COUNT(1) AS dish_cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(forecast_qty) AS sum_for_qty

    FROM base
    WHERE target_ds >= '20260620'
    GROUP BY
        target_ds,
        manager_region_name,
        pos_store_id,
        store_code,
        store_name
)

-- SELECT
--     target_ds,
--     manager_region_name,
--     pos_store_id,
--     store_code,
--     store_name,

--     ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
--     ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
--     ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
--     ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,

--     dish_cnt,
--     total_sale_quantity,
--     sum_for_qty
-- FROM metrics
-- ORDER BY
--     forecast_comprehensive_deviation DESC
--     ,target_ds DESC
SELECT count(1),SUM(if(forecast_comprehensive_deviation>0.5,1,0)),SUM(if(forecast_comprehensive_deviation>0.4,1,0)) as b4,SUM(if(forecast_comprehensive_deviation>0.3,1,0)) as b3
from metrics
;