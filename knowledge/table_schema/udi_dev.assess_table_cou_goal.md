<!-- generated-from-code-ddl -->
# `udi_dev.assess_table_cou_goal`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/12.引流桌数_核销张数飞书自动化推送.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 排序 |
| `activity_type1` | `STRING` | 权益类型 |
| `goal_table_cou` | `STRING` | 考核桌数目标 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` |  |
