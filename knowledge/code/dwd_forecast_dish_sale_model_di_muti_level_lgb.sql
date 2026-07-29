--odps sql 
--********************************************************************--
--创建时间:2026-05-21 10:32:53
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.type.system.odps2 = true;

WITH base AS (
    SELECT
        anchor_ds,
        target_ds AS forecast_date,
        store_code,
        dish_unicode,
        model_pred,
        ds,
        type AS calc_log
    FROM argo_2.src_oss_muti_model_forecast_end
    WHERE ds = ${bizdate} and dish_unicode!=''
      AND anchor_ds = ds
),

-- 预测干预口子：按预测日期配置倍率
intervene AS (
    SELECT '20260520' AS forecast_date, 1.1 AS ratio
    -- 后续可继续 union all
    -- UNION ALL SELECT '20260521', 0.9
)

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION (ds='${bizdate}', source='muti_level_lgb')
SELECT
    ys.store_code,
    ys.dish_unicode,
    ys.forecast_date,
    ys.model_pred * COALESCE(itv.ratio, 1.0) AS forecast_qty,
    CASE
        WHEN itv.ratio IS NOT NULL
        THEN CONCAT(ys.calc_log, '_intervene_ratio_', CAST(itv.ratio AS STRING))
        ELSE ys.calc_log
    END AS calc_log,
    '' AS version
FROM base ys
LEFT JOIN intervene itv
    ON ys.forecast_date = itv.forecast_date
;

---

-- SELECT
--   anchor_ds,
--   target_ds,sum(model_pred)
--  FROM argo_2.src_oss_muti_model_forecast_end
--  WHERE ds = '20260520' and anchor_ds =ds
--  GROUP BY anchor_ds,target_ds;

-- ---
-- SELECT
--   forecast_date,
--   sum(forecast_qty)

--  FROM alg_prd_dev.dwd_forecast_dish_sale_model_di
--  WHERE ds = '20260520' 
--  AND source = 'muti_level_lgb' GROUP BY forecast_date;
--  --
--      SELECT
--         anchor_ds,
--         target_ds AS forecast_date,
--         store_code,
--         dish_unicode,
--         model_pred,
--         ds,
--         type AS calc_log
--     FROM argo_2.src_oss_muti_model_forecast_end
--     WHERE ds = ${bizdate} and dish_unicode='';

-- SELECT
--   source,forecast_date,SUM(forecast_qty)
--  FROM alg_prd.dwd_forecast_dish_sale_model_di
--  WHERE ds = '20260520' 
--  AND (source = 'muti_level_lgb' or source='lgbm_stats' )
--  GROUP BY source,forecast_date;

