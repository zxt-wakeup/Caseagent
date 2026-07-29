--odps sql 
--********************************************************************--
--创建时间:2026-05-02 16:52:22
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- 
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
--
set odps.sql.type.system.odps2 = true;

SELECT
  anchor_ds,
  target_ds, -- target 为 0501
  store_code,
  dish_unicode,
  dish_type_children_code,
  model_pred as pred_value,
  ds
 FROM argo_2.src_oss_forecast_end
 WHERE ds = '20260502';


 ---
SELECT
  anchor_ds,
  target_ds 
 FROM argo_2.src_oss_forecast_end
 WHERE ds = '20260502'
 GROUP BY anchor_ds,target_ds;

 ---

 ----
 set odps.sql.type.system.odps2 = true;

-- 参数说明（请在实际执行前替换或通过调度传入）
-- ${bizdate}   : 目标日期，例如 20260501
-- ${duration}  : 回溯天数，需为整数，计算偏差时通常设为 0（仅当天）
-- ${anchor_ds} : 预测锚定日期，例如 20260430

WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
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
        WHERE  ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.ds
),
forecast_data AS (
    SELECT
        store_code,
        dish_unicode,
        model_pred AS for_qty,
        target_ds
    FROM argo_2.src_oss_forecast_end
    WHERE ds > '${bizdate_5}'
      AND anchor_ds = ds   
      and target_ds = REPLACE(CAST(DATE_SUB(TO_DATE(anchor_ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
)
SELECT
    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0))) 
    / SUM(actual.sale_quantity) AS comprehensive_deviation,
        SUM(
        IF(
            actual.sale_quantity > 0
            AND ABS(actual.sale_quantity - forecast.for_qty) > 5
            AND ABS(actual.sale_quantity - forecast.for_qty) / actual.sale_quantity > 0.2,
            1,
            0
        )
    ) / COUNT(1) AS badcase_rate,

    -- 正向偏差：预测偏高
    SUM(IF(forecast.for_qty > actual.sale_quantity, forecast.for_qty - actual.sale_quantity, 0))
        / SUM(actual.sale_quantity) AS positive_deviation,

    -- 负向偏差：预测偏低
    SUM(IF(forecast.for_qty < actual.sale_quantity, actual.sale_quantity - forecast.for_qty, 0))
        / SUM(actual.sale_quantity) AS negative_deviation,

    COUNT(1) as cnt ,actual.ds
FROM actual_sales_data actual
INNER JOIN forecast_data forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   and actual.ds = forecast.target_ds
where actual.sale_quantity>0
   GROUP BY actual.ds;


---
-- ODPS SQL
-- 功能：计算2026-05-01实际销量 vs 预测值（anchor_ds='20260430'）的综合偏差
-- 综合偏差 = SUM(ABS(实际-预测)) / SUM(实际)

set odps.sql.type.system.odps2 = true;

WITH
-- 实际销量：2026-05-01当天
actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,                               -- 实际日期 = 20260501
        SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        -- 当日有效菜品
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds = '20260501'               -- 实际销售日期
    ) a
    LEFT JOIN (
        -- 当日销量汇总
        SELECT
            dish_connect_stan_id,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
            ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds = '20260501'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.ds
),

-- 预测值：目标日期 = 2026-05-01，锚定日期 = 2026-04-30
forecast_data AS (
    SELECT
        store_code,
        dish_unicode,
        target_ds,                          -- 预测目标日期
        model_pred AS for_qty
    FROM argo_2.src_oss_forecast_end
    WHERE ds = '20260501'                  -- 分区日期（根据原始查询保持为20260501）
      AND anchor_ds = '20260430'           -- 锚定日期
      AND target_ds = '20260501'           -- 预测目标日期 = 实际销售日期
)

-- 综合偏差计算（INNER JOIN 确保只计算有预测的商品/门店）
SELECT
    SUM(ABS(NVL(actual.sale_quantity, 0) - NVL(forecast.for_qty, 0))) 
    / SUM(actual.sale_quantity) AS comprehensive_deviation
FROM actual_sales_data actual
INNER JOIN forecast_data forecast
    ON actual.store_code = forecast.store_code
   AND actual.dish_unicode = forecast.dish_unicode
   AND actual.ds = forecast.target_ds;      -- 关键：实际日期 = 预测目标日期