# argo_2.dwd_jxc_smooth_ordering_store_date_df

## 来源任务
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `higt_date` | `STRING` | 高峰日 |
| `kg_theo_shipment` | `DOUBLE` | 千克订货数量 |
| `no_ai_kg_theo_shipment` | `DOUBLE` | 非智能开货千克订货数量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
