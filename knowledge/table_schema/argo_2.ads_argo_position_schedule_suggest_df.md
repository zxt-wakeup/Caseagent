# argo_2.ads_argo_position_schedule_suggest_df

## 来源任务
- `knowledge/code/ads_argo_position_gap_time_df.sql`
- `knowledge/code/ads_argo_position_schedule_suggest_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `data_type` | `STRING` | 日期类型 |
| `all_people_num` | `BIGINT` | 门店总需求人数 |
| `priority` | `INT` | 岗位优先级，数值越小优先级越高 |
| `position_code` | `STRING` | 岗位编码 |
| `position_name` | `STRING` | 岗位名称 |
| `position_people_num` | `BIGINT` | 岗位建议排班人数 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
