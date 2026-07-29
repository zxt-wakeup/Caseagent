<!-- generated-from-code-ddl -->
# `alg_prd.src_algo_material_recommend_inventory_level_store_list_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表__2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_codes` | `STRING` | 门店 |
| `material_codes` | `STRING` | 物料 |
| `material_name` | `STRING` | 物料名 |
| `inventory_level` | `STRING` | 水位 |
| `inventory_level_unit` | `STRING` | 水位单位 |
| `order_num` | `STRING` | 订货量 |
| `order_num_unit` | `STRING` | 订货单位 |
| `order_type` | `STRING` | 订货方式 |
| `inventory_level_unit_code` | `STRING` | 水位线单位代码 |
| `order_num_unit_code` | `STRING` | 订货单位代码 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
