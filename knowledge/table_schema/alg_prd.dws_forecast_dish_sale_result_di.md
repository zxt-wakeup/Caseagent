# alg_prd.dws_forecast_dish_sale_result_di

## 来源任务
- `knowledge/code/dwd_dish_hour_forecast_df.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `forecast_date` | `STRING` | 预测日期 |
| `forecast_qty` | `STRING` | 预测销量 |
| `calc_log` | `STRING` | 预测日志 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
