# argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_code` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_unit_code` | `STRING` |  |
| `surplus_available_stock` | `DOUBLE` |  |
| `available_stock` | `DOUBLE` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
