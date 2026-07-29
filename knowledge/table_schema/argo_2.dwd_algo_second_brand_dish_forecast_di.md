# argo_2.dwd_algo_second_brand_dish_forecast_di

## 来源任务
- `knowledge/code/dwd_algo_second_brand_dish_forecast_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `shop_id` | `STRING` | 运营自建ID |
| `pos_store_id` | `STRING` | POS门店ID |
| `item_code` | `STRING` | 菜品ID |
| `item_name` | `STRING` | 菜品名称 |
| `big_class_id` | `STRING` | 大类ID |
| `big_class_name` | `STRING` | 大类名称 |
| `small_class_id` | `STRING` | 小类ID |
| `small_class_name` | `STRING` | 小类名称 |
| `forecast_date` | `STRING` | 预测时间 |
| `forecast_qty` | `DOUBLE` | 预测菜品销量 |
| `forecas_strategy` | `STRING` | 预测策略 |
| `algo_version` | `STRING` | 算法版本 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
