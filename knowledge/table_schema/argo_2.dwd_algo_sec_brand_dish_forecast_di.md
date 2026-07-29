# argo_2.dwd_algo_sec_brand_dish_forecast_di

## 来源任务
- `knowledge/code/dwd_algo_sec_brand_dish_forecast_di.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `shop_id` | `STRING` | 运营自建ID |
| `pos_store_id` | `STRING` | POS门店ID |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `forecast_date` | `STRING` | 预测时间 |
| `forecast_qty` | `DOUBLE` | 预测菜品销量 |
| `forecast_strategy` | `STRING` | 预测策略 |
| `algo_version` | `STRING` | 算法版本 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
