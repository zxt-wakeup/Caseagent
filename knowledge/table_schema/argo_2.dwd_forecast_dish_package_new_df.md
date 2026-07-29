# argo_2.dwd_forecast_dish_package_new_df

## 来源任务
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_package_new_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `adb_time` | `STRING` | 业务日期 |
| `act_dish_code` | `STRING` | 套餐菜品编码 |
| `act_dish_name` | `STRING` | 套餐菜品名称 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `dish_type_children_name` | `STRING` | 菜品小类名称 |
| `area_city_id` | `STRING` | 城市id |
| `pro_id` | `STRING` | 省份id |
| `real_qty` | `STRING` | 实际销量 |
| `ds` | `STRING` |  |
| `type` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
