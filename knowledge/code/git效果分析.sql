--odps sql 
--********************************************************************--
--创建时间:2026-07-15 11:11:36
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- 2) 对齐后的记录，看预测值/日志/版本是否有差异
with dev as (
  select
    nvl(cast(store_code as string), '__NULL__') as store_code_key,
    nvl(cast(dish_code as string), '__NULL__') as dish_code_key,
    nvl(cast(dish_unicode as string), '__NULL__') as dish_unicode_key,
    nvl(cast(adb_time as string), '__NULL__') as adb_time_key,
    nvl(cast(source as string), '__NULL__') as source_key,
    qty, calc_log, version
  from alg_prd_dev.dwd_takeaway_forecast_model_di
  where ds = '20260713' and source = 'lgbm'
),
prod as (
  select
    nvl(cast(store_code as string), '__NULL__') as store_code_key,
    nvl(cast(dish_code as string), '__NULL__') as dish_code_key,
    nvl(cast(dish_unicode as string), '__NULL__') as dish_unicode_key,
    nvl(cast(adb_time as string), '__NULL__') as adb_time_key,
    nvl(cast(source as string), '__NULL__') as source_key,
    qty, calc_log, version
  from alg_prd.dwd_takeaway_forecast_model_di
  where ds = '20260713' and source = 'lgbm'
),
matched as (
  select
    dev.qty as qty_dev,
    prod.qty as qty_prod,
    dev.calc_log as calc_log_dev,
    prod.calc_log as calc_log_prod,
    dev.version as version_dev,
    prod.version as version_prod
  from dev
  join prod
    on dev.store_code_key = prod.store_code_key
   and dev.dish_code_key = prod.dish_code_key
   and dev.dish_unicode_key = prod.dish_unicode_key
   and dev.adb_time_key = prod.adb_time_key
   and dev.source_key = prod.source_key
)
select
  count(1) as matched_rows,
  sum(case when nvl(qty_dev, 0) <> nvl(qty_prod, 0) then 1 else 0 end) as qty_diff_rows,
  sum(case when nvl(calc_log_dev, '__NULL__') <> nvl(calc_log_prod, '__NULL__') then 1 else 0 end) as calc_log_diff_rows,
  sum(case when nvl(version_dev, '__NULL__') <> nvl(version_prod, '__NULL__') then 1 else 0 end) as version_diff_rows,
  sum(abs(nvl(qty_prod, 0) - nvl(qty_dev, 0))) as qty_abs_diff_sum,
  max(abs(nvl(qty_prod, 0) - nvl(qty_dev, 0))) as qty_max_abs_diff
from matched;


---


SELECT
  col0,
  pos_cnt,
  store_code,
  package_dish_code,
  store_name,
  package_dish_name,
  baseline_for,
  forecast_horizon_days,
  single_pred,
  single_pred_calibrated,
  single_pred_blend_calibrated,
  ds
 FROM alg_prd.src_package_forecast
 WHERE ds = '20260717v1';
 --
 SELECT
  col0,
  pos_cnt,
  store_code,
  package_dish_code,
  store_name,
  package_dish_name,
  baseline_for,
  forecast_horizon_days,
  single_pred,
  single_pred_calibrated,
  single_pred_blend_calibrated,
  ds
 FROM alg_prd.src_package_forecast
 WHERE ds = '20260717';



 ---
 SELECT
  col0
 FROM alg_prd.src_package_forecast
 WHERE ds = '20260717v1'
 GROUP BY col0;

 ---
  SELECT
  *
 FROM alg_prd.src_package_forecast
 WHERE ds = '20260718v1';

---
  SELECT
  *
 FROM alg_prd.src_package_forecast
 WHERE ds = '20260718';