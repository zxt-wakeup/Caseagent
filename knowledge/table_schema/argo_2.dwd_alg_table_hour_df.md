# argo_2.dwd_alg_table_hour_df

## 来源任务
- `knowledge/code/ads_alg_table_hour_df.sql`
- `knowledge/code/dwd_alg_table_hour_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | POS门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `adb_time` | `STRING` | 业务日期 |
| `open_time` | `STRING` | 时段 |
| `table_cnt` | `STRING` | 时段内桌数 |
| `day_table_cnt` | `STRING` | 当天总桌数 |
| `date_type` | `STRING` | 日期类型 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
