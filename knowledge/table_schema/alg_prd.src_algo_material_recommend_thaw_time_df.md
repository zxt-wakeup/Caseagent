<!-- generated-from-code-ddl -->
# `alg_prd.src_algo_material_recommend_thaw_time_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表__2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_name` | `STRING` | 映射物料名称 |
| `material_code` | `STRING` | 映射物料编码 |
| `stockpile_type` | `STRING` | 存储类别 |
| `thaw_time` | `STRING` | 可用日 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
