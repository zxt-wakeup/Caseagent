<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_scm_config_field_type`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表sql.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `INT` | 主键Id |
| `config_name` | `STRING` | 配置项名称 |
| `config_code` | `STRING` | 配置项code |
| `is_delete` | `INT` | 是否删除（0-正常，1-删除） |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
