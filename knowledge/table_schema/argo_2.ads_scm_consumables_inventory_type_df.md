# argo_2.ads_scm_consumables_inventory_type_df

## 来源任务
- `knowledge/code/ads_scm_consumables_inventory_type_df.sql`
- `knowledge/code/de_feishu_push_consum_inventory_type_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_name` | `STRING` | 门店名称 |
| `parent_category_name` | `STRING` | 父项品类名称 |
| `material_code` | `STRING` | 物料名称 |
| `material_name` | `STRING` | 物料编码 |
| `consumables_type` | `STRING` | 消耗品盘点类型 |
| `safe_day` | `STRING` | 保质期 |
| `cutoff_flag` | `STRING` | 早截单标识 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
