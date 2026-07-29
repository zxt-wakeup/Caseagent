# argo_2.dwd_scm_inventory_replace_hf

## 来源任务
- `knowledge/code/ads_argo_realtime_inventory_ontheway_hf.sql`
- `knowledge/code/dwd_scm_inventory_replace_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_code` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_unit_code` | `STRING` |  |
| `material_unit_name` | `STRING` |  |
| `surplus_available_stock` | `DOUBLE` |  |
| `available_stock` | `DOUBLE` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
