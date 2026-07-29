# argo_2.src_t_dish_prepare_shift_config

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_position_gap_time_df.sql`
- `knowledge/code/ads_argo_position_schedule_suggest_df.sql`
- `knowledge/code/src_t_dish_prepare_shift_config.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增主键 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称快照 |
| `group_role_code` | `STRING` | 小组岗位编码 |
| `group_role_name` | `STRING` | 小组岗位名称快照 |
| `workday_shift_minutes` | `DECIMAL(38,18)` | 工作日班次标准时长，单位分钟，支持 1 位小数 |
| `holiday_shift_minutes` | `DECIMAL(38,18)` | 节假日班次标准时长，单位分钟，支持 1 位小数 |
| `last_import_batch_no` | `STRING` | 最近一次导入批次号 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `create_by` | `STRING` | 创建人 |
| `update_by` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
