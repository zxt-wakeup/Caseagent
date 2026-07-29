<!-- generated-from-code-ddl -->
# `alg_prd.ads_alg_check_data_config`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ads_alg_check_data_config.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `table_name` | `STRING` |  |
| `check_rule` | `STRING` |  |
| `check_task_hour` | `STRING` |  |
| `check_task_realtime` | `INT` |  |
| `group_by_cols` | `STRING` |  |
| `task_type` | `STRING` |  |
| `sql_where` | `STRING` |  |

## 分区

DDL 中未声明分区字段。
