# argo_2.ads_scm_recent_change_tag_df

## 来源任务
- `knowledge/code/ads_scm_recent_change_tag_df.sql`
- `knowledge/code/de_feishu_push_three_days_abnormal_inv_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料名称 |
| `material_name` | `STRING` | 物料编码 |
| `safe_day` | `STRING` | 保质期 |
| `if_consumable` | `STRING` | 消耗品标识 |
| `change_time` | `STRING` | 最近一次盘点时间 |
| `old_amount` | `STRING` | 盘点前可用库存 |
| `change_amount` | `STRING` | 盘差 |
| `change_tag` | `STRING` | 盘点标识 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
