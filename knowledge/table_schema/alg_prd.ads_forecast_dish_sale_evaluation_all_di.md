# alg_prd.ads_forecast_dish_sale_evaluation_all_di

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`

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
| `calc_date` | `STRING` | 计算日 |
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
| `calc_date_t` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
| `calc_date_t` | `STRING` |  |
