# argo_2.dwd_forecast_dish_basedata_df

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/dwd_forecast_dish_basedata_df.sql`
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `sale_quantity` | `BIGINT` | 销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
