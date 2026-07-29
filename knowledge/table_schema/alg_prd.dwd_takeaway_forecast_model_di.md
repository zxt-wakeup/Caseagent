# alg_prd.dwd_takeaway_forecast_model_di

## 来源任务
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `adb_time` | `STRING` | 业务日期 |
| `qty` | `STRING` | 预测销量 |
| `calc_log` | `STRING` | 日志 |
| `version` | `STRING` | 版本号 |
| `ds` | `STRING` |  |
| `source` | `STRING` | 类型：hw/lgbm等 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `source` | `STRING` | 类型：hw/lgbm等 |
