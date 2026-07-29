# argo_2.ads_argo_store_quota_df

## 来源任务
- `knowledge/code/ads_argo_store_quota_df.sql`
- `knowledge/code/de_feishu_push_material_quota_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | id |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `quota_cycle` | `STRING` | 配额周期 |
| `total_fee` | `DECIMAL(12,4)` | 总费用 |
| `used_fee` | `DOUBLE` | 已使用费用 |
| `remaining_fee` | `DOUBLE` | 剩余费用 |
| `fee_usage_rate` | `DOUBLE` | 费用使用率 |
| `sync_type` | `STRING` | 周期类型 |
| `algorithm_sync_ime` | `STRING` | 算法同步时间 |
| `create_time` | `DATETIME` | 创建时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
