<!-- generated-from-code-ddl -->
# `alg_prd.src_algo_material_recommend_non_daily_store_leading_time_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表__2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名 |
| `store_code` | `STRING` | 门店 |
| `material_name` | `STRING` | 物料名 |
| `material_code` | `STRING` | 物料 |
| `non_daily_leading_time` | `STRING` | 到货周期 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
