# udi.src_chain_scm_stock_material_unit_df

## 来源任务
- `knowledge/code/dwd_jxc_scm_material_unit_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 基本单位code |
| `material_base_unit_name` | `STRING` | 基本单位名称 |
| `material_unit_code` | `STRING` | 物料单位code |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `unit_denominator` | `INT` | 分母 |
| `unit_molecule` | `INT` | 分子 |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `modifier` | `STRING` |  |
| `modify_time` | `DATETIME` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
