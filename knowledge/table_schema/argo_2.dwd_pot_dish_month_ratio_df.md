# argo_2.dwd_pot_dish_month_ratio_df

## 来源任务
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_type_children_code` | `STRING` | 小类编码 |
| `qty_hj` | `STRING` | 累计销量 |
| `practice_all` | `STRING` | 口味类型 |
| `qty_dx` | `STRING` | 口味销量 |
| `dl_ro` | `STRING` | 占比 |
| `id` | `STRING` | 口味关联id |
| `taste_type_id` | `STRING` | 口味类别id |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
