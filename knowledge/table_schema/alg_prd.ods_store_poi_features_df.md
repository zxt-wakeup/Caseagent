# alg_prd.ods_store_poi_features_df

## 来源任务
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店id |
| `store_name` | `STRING` | 门店名称 |
| `num_residence` | `STRING` | 住宅数量（380m） |
| `num_school` | `STRING` | 学校数量（380m） |
| `num_shopping` | `STRING` | 购物数量（380m） |
| `num_catering` | `STRING` | 餐饮数量（380m） |
| `num_sights` | `STRING` | 风景名胜数量（500m） |
| `etl_time` | `STRING` | 数据写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
