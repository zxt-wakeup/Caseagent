# alg_prd.ads_forecast_dish_sale_evaluation_di

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_forecast_dish_sale_monitor_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `store_code` | `STRING` | 门店编码 |
| `adb_time` | `STRING` | 业务日期 |
| `data_time` | `DATETIME` | 业务时间 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `dish_type_children_name` | `STRING` | 菜品小类名称 |
| `forecast_qty` | `DOUBLE` | 预测销量 |
| `real_qty` | `DOUBLE` | 实际销量 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `model_name` | `STRING` | 模型名称 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `calc_log` | `STRING` | 预测日志 |
| `ds` | `STRING` |  |
| `model` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
