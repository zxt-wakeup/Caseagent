# argo_2.dwd_forecast_store_manual_df

## 来源任务
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `start_ds` | `STRING` | 开始时间 |
| `end_ds` | `STRING` | 结束时间 |
| `cur_day` | `STRING` | 当前时间 |
| `weight` | `STRING` | 权重 |
| `is_er` | `STRING` | 是否有有效Y有效N无效 |
| `code` | `STRING` | 编码 |
| `son_code` | `STRING` | 子编码 |
| `name` | `STRING` | 名称 |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` |  |
| `type` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
