--odps sql 
--********************************************************************--
--创建时间:2026-04-15 16:34:38
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_package_model_new_hzy_di (
    store_code STRING COMMENT '门店编码',
    package_dish_code STRING COMMENT '套餐编码',
        adb_time string comment '预测日期',
    pred_pos_cnt DOUBLE COMMENT '预测套餐销量'
)
PARTITIONED BY (
    ds STRING COMMENT '日期'
)
STORED AS aliorc
TBLPROPERTIES ('comment'='套餐销量预测结果表');



---
SELECT
  store_code,
  package_dish_code,
  adb_time,
  pred_pos_cnt,
  ds
 FROM alg_prd.dwd_forecast_package_model_new_hzy_di
 WHERE ds = '20260320';

 --
 SELECT
  store_code,
  package_dish_code,
  adb_time,
  pred_pos_cnt,
  ds
 FROM alg_prd.dwd_forecast_package_model_new_hzy_di
 WHERE ds = '20260321';

 --
SELECT
  store_code,
  store_name,
  province_name,
  city_name,
  package_dish_code,
  package_dish_name,
  rel_qty,
  for_qty,
  adb_time,
  ds
 FROM alg_prd.ads_forecast_package_model_new_revise_di
 WHERE ds = '20260323';

 --
 SELECT replace(use_date,'-','') as use_date,date_attribute
  FROM alg_prd.ads_alg_ieos_marketing_calendar_df
        WHERE ds = max_pt('alg_prd.ads_alg_ieos_marketing_calendar_df');

---
SELECT
  store_code,
  dish_unicode,
  sale_quantity,
  real_qty,
  ratio,
  date_type,
  version,
  ds
 FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di
 WHERE ds = '20260426';