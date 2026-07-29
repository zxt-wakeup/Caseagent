<!-- generated-from-code-ddl -->
# `alg_prd_dev.de_seal_pushed_version_record`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ts2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `version` | `STRING` | 版本号 |
| `push_time` | `STRING` | 数据推送时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
| `type` | `STRING` |  |
