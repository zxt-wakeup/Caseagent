<!-- generated-from-code-ddl -->
# `alg_prd.src_algo_material_recommend_storage_space_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/原料兜底策略.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店编码 |
| `category_name` | `STRING` | 分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名 |
| `order_packaged_num` | `STRING` | 库房最多存整件数 |
| `order_packaged_unit_name` | `STRING` | 开货单位name |
| `order_packaged_unit_code` | `STRING` | 开货单位code |
| `order_unpackaged_num` | `STRING` | 酒水吧最多存量 |
| `order_unpackaged_unit_name` | `STRING` | 开货单位name |
| `order_unpackaged_unit_code` | `STRING` | 开货单位code |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
