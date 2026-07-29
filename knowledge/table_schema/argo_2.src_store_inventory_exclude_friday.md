# argo_2.src_store_inventory_exclude_friday

## 来源任务
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/src_store_inventory_exclude_friday.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `expect_inventory_time` | `STRING` | 期望盘点时间 |
| `store_name` | `STRING` | 门店名称 |
| `promotion_time` | `STRING` | 推广时间 |
| `remark` | `STRING` | 备注 |
| `friday_exclude` | `STRING` | 周五不算盘点 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
