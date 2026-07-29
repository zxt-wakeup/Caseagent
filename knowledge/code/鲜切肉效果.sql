--odps sql 
--********************************************************************--
--创建时间:2026-07-07 17:12:29
--创建者:骆云鹏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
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
      AND a.store_code = '107515' 
      AND s.forecast_qty IS NOT NULL  and s.source2!='dish_new_v2'  -- 新品与非新品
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
         and dish_code IN (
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
    GROUP BY
        target_ds
)

SELECT
    target_ds,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation, -- 预测偏差
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,  -- badecase率
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,  -- 正向偏差
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,  -- 负向偏差
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
ORDER BY    target_ds DESC;