# alg_prd.dwd_forecast_dish_classify_reg_fix_di

## 来源任务
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `area_city_id` | `STRING` | 城市编码 |
| `area_level` | `STRING` | 城市等级 |
| `pro_id` | `STRING` | 省份id |
| `mj` | `STRING` | 是否美甲 |
| `dish_type_children_code` | `STRING` | 菜品分类编码 |
| `day_of_week` | `STRING` | 周几(0-7,0对应周天) |
| `adb_time` | `STRING` | 业务时间 |
| `qty` | `BIGINT` | 销量(节日为替换后) |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
