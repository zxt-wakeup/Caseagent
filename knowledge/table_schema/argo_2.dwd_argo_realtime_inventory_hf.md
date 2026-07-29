# argo_2.dwd_argo_realtime_inventory_hf

## 来源任务
- `knowledge/code/dwd_argo_realtime_inventory_hf.sql`
- `knowledge/code/dwd_scm_inventory_replace_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `surplus_available_stock` | `DOUBLE` | 剩余库存 |
| `available_stock` | `DOUBLE` | 剩余可用库存 |
| `source` | `STRING` | 来源 |
| `change_time` | `DATETIME` | 变更时间 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `pos_store_id` | `STRING` | pos门店id |
| `material_name` | `STRING` | 物料名称 |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
