# alg_prd.ods_forecast_dish_sale_statistics_fix_di

## 来源任务
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `sale_quantity` | `STRING` | 菜品销量 |
| `real_qty` | `STRING` | 营业桌数 |
| `ratio` | `STRING` | 菜品点击率 |
| `date_type` | `STRING` | 日期类型 |
| `version` | `STRING` | 日志 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
