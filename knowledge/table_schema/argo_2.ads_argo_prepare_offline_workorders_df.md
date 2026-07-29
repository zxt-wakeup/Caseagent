# argo_2.ads_argo_prepare_offline_workorders_df

## 来源任务
- `knowledge/code/ads_argo_prepare_offline_workorders_df.sql`
- `knowledge/code/de_qinyi_prepare_offline_workorders_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `forecast_date` | `STRING` | 预测日期 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称快照 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `prepare_time` | `STRING` | 备菜工时 |
| `dish_name` | `STRING` | 工单名称 |
| `standard_name` | `STRING` | 菜品规格 |
| `group_role_code` | `STRING` | 建议岗位编码 |
| `group_role_name` | `STRING` | 建议岗位 |
| `take_time` | `STRING` | 建议备制时段 |
| `suggest_take_nums` | `STRING` | 菜品建议备菜量 |
| `suggest_take_times` | `STRING` | 菜品建议备菜时长（分钟） |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
