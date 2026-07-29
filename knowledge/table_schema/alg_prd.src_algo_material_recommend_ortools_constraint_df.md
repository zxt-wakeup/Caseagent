<!-- generated-from-code-ddl -->
# `alg_prd.src_algo_material_recommend_ortools_constraint_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表__2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `constraint_id` | `STRING` | 约束条件id |
| `constraint_type` | `STRING` | 约束类型/名称 |
| `whether_split_store` | `STRING` | 是否拆分门店 |
| `store_code` | `STRING` | 门店list |
| `whether_split_material` | `STRING` | 是否拆分物料 |
| `material_code` | `STRING` | 物料list |
| `constraint_param` | `STRING` | 约束参数 |
| `constraint_symbol` | `STRING` | 约束符号 |
| `constraint_values` | `STRING` | 约束值 |
| `must_or_not` | `STRING` | 是否必须 |
| `creat_time` | `STRING` | 创建时间 |
| `effective_time` | `STRING` | 生效时间 |
| `failure_time` | `STRING` | 失效时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
