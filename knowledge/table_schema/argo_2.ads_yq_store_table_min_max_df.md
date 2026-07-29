# argo_2.ads_yq_store_table_min_max_df

## 来源任务
- `knowledge/code/ads_yq_store_table_min_max_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `table_num_min` | `STRING` | 低峰桌数销量 |
| `table_num_max` | `STRING` | 高峰桌数销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
