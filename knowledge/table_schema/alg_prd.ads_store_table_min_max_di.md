# alg_prd.ads_store_table_min_max_di

## 来源任务
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `table_num_min` | `STRING` | 低峰桌数销量 |
| `table_num_max` | `STRING` | 高峰桌数销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
