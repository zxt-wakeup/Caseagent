# argo_2.src_sealstock_scm_material_grounding_history_hf

## 来源任务
- `knowledge/code/src_sealstock_scm_material_grounding_history_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `shop_id` | `STRING` | 门店id |
| `customer_code` | `STRING` | 门店customerCode |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `grounding_time` | `DATETIME` | 上架时间 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `pt` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `pt` | `STRING` |  |
