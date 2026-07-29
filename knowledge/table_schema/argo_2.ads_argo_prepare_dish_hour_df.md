# argo_2.ads_argo_prepare_dish_hour_df

## 来源任务
- `knowledge/code/ads_argo_position_gap_time_df.sql`
- `knowledge/code/ads_argo_position_schedule_suggest_df.sql`
- `knowledge/code/ads_argo_prepare_dish_day_df.sql`
- `knowledge/code/ads_argo_prepare_dish_hour_df.sql`
- `knowledge/code/ads_argo_prepare_offline_workorders_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `data_type` | `STRING` | 日期类型 |
| `hh` | `INT` | 小时，取值范围通常为0-23 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_name` | `STRING` | 菜品规格 |
| `category_name` | `STRING` | 菜品分类 |
| `group_role_code` | `STRING` | 菜品绑定小组岗位编码 |
| `group_role_name` | `STRING` | 菜品绑定小组岗位名称 |
| `window_can_prepare` | `STRING` | 上菜房是否可备 |
| `hour_sale_cnt` | `DOUBLE` | 菜品小时预测销量 |
| `prepare_standard_seconds` | `DECIMAL(38,18)` | 菜品备菜标准工时（秒） |
| `sum_time` | `DECIMAL(38,18)` | 小时菜品原始预测备菜工时（秒）,菜品预测备菜量×菜品备菜标准工时（秒) |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
