# alg_prd.ods_takeaway_forecast_dish_di

## 来源任务
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `area_city_id` | `STRING` | 城市ID |
| `pro_id` | `STRING` | 省份ID |
| `day_of_week` | `STRING` | 星期几 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_type` | `STRING` | 类型1菜品2锅底 |
| `dish_category_code` | `STRING` | 后台分类id |
| `dish_name` | `STRING` | 菜品名称 |
| `sale_quantity` | `DOUBLE` | 销量 |
| `tax_rate` | `STRING` | 税率 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
