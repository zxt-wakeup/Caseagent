<!-- generated-from-code-ddl -->
# `alg_prd_dev.dwd_forecast_dish_package_feature_pkg_is_available_test`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/dwd_forecast_dish_package_feature_df_is_available_today.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` |  |
| `store_name` | `STRING` |  |
| `package_dish_code` | `STRING` |  |
| `package_dish_name` | `STRING` |  |
| `area_city_id` | `STRING` |  |
| `pro_id` | `STRING` |  |
| `combo_for_psnnum` | `STRING` |  |
| `ds` | `STRING` |  |
| `day_of_week` | `STRING` |  |
| `sold_start_time` | `DATETIME` |  |
| `sold_ent_time` | `DATETIME` |  |
| `use_start_date` | `DATETIME` |  |
| `use_end_date` | `DATETIME` |  |
| `coupon_cnt` | `BIGINT` |  |
| `ch_offline` | `INT` |  |
| `ch_unlimited` | `INT` |  |
| `ch_live` | `INT` |  |
| `ch_live_card` | `INT` |  |
| `date_type_fixed` | `INT` |  |
| `date_type_range` | `INT` |  |
| `time_limited` | `INT` |  |
| `time_all_day` | `INT` |  |
| `avail_mon` | `INT` |  |
| `avail_tue` | `INT` |  |
| `avail_wed` | `INT` |  |
| `avail_thu` | `INT` |  |
| `avail_fri` | `INT` |  |
| `avail_sat` | `INT` |  |
| `avail_sun` | `INT` |  |
| `restrict_weekday_cnt` | `DOUBLE` |  |
| `restrict_date_cnt` | `DOUBLE` |  |
| `has_holiday_rule` | `INT` |  |
| `has_date_rule` | `INT` |  |
| `has_time_period_rule` | `INT` |  |
| `is_sale` | `INT` |  |
| `is_available_today` | `INT` |  |
| `day_weather_code` | `STRING` |  |
| `day_air_temperature` | `STRING` |  |
| `night_weather_code` | `STRING` |  |
| `night_air_temperature` | `STRING` |  |
| `num_residence` | `STRING` |  |
| `num_school` | `INT` |  |
| `num_shopping` | `INT` |  |
| `num_catering` | `INT` |  |
| `num_sights` | `INT` |  |
| `pos_cnt` | `BIGINT` |  |
| `avg_temp` | `DOUBLE` |  |
| `diurnal_temp_diff` | `DOUBLE` |  |
| `is_bad_weather` | `INT` |  |
| `is_marketing` | `INT` |  |
| `is_solar_term` | `INT` |  |
| `is_working_day` | `INT` |  |
| `holiday_type` | `INT` |  |
| `other_holiday_type` | `INT` |  |
| `is_holiday` | `INT` |  |
| `is_weekend` | `INT` |  |
| `is_makeup_workday` | `INT` |  |
| `days_to_holiday` | `INT` |  |
| `days_after_holiday` | `INT` |  |
| `is_holiday_lead_1` | `INT` |  |
| `is_holiday_lead_3` | `INT` |  |
| `is_holiday_lead_7` | `INT` |  |
| `is_holiday_lag_1` | `INT` |  |
| `is_holiday_lag_3` | `INT` |  |
| `is_holiday_lag_7` | `INT` |  |
| `holiday_span_day_idx` | `INT` |  |
| `holiday_span_days` | `BIGINT` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `dayss` | `STRING` |  |
