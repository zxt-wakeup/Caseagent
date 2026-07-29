# udi.src_chain_scm_min_quantity_config

## 来源任务
- `knowledge/code/dwd_jxc_store_material_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` |  |
| `shop_name` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_name` | `STRING` |  |
| `unit_code` | `STRING` |  |
| `unit_name` | `STRING` |  |
| `min_quantity` | `DECIMAL(38,18)` |  |
| `supplier_code` | `STRING` |  |
| `supplier_name` | `STRING` |  |
| `sync_shuhai_flag` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `modifier` | `STRING` |  |
| `modify_time` | `DATETIME` |  |
| `dr` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
