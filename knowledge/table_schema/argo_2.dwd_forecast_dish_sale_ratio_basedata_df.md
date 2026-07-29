# argo_2.dwd_forecast_dish_sale_ratio_basedata_df

## 来源任务
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店ID |
| `area_city_id` | `STRING` | 城市ID |
| `pro_id` | `STRING` | 省份ID |
| `day_of_week` | `STRING` | 星期几 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `sale_quantity` | `BIGINT` | 销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
