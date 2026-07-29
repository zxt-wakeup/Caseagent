# argo_2.dwd_forecast_table_manual_df

## 来源任务
- `knowledge/code/dwd_forecast_table_manual_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `start_ds` | `STRING` | 开始时间 |
| `end_ds` | `STRING` | 结束时间 |
| `cur_day` | `STRING` | 当前日期 |
| `weight` | `STRING` | 权重 |
| `is_er` | `STRING` | 是否有有效Y有效N无效 |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
