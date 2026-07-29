# argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df

## 来源任务
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_code` | `STRING` | 门店code |
| `shop_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料code |
| `material_unit_code` | `STRING` | 物料单位code |
| `surplus_available_stock` | `DOUBLE` | 剩余可用库存 |
| `available_stock` | `DOUBLE` | 可用库存 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
