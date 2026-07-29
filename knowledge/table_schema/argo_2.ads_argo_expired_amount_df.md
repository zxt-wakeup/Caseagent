# argo_2.ads_argo_expired_amount_df

## 来源任务
- `knowledge/code/ads_argo_all_summary_df.sql`
- `knowledge/code/ads_argo_expired_amount_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `money` | `DOUBLE` | 总金额 |
| `total_store_cnt` | `BIGINT` | 门店总数 |
| `total_days` | `BIGINT` | 总天数 |
| `avg_money` | `DOUBLE` | 天均过期金额 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
