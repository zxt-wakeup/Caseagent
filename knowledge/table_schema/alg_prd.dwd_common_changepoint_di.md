<!-- generated-from-code-ddl -->
# `alg_prd.dwd_common_changepoint_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/create_table__5.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店code |
| `change_direction` | `INT` | 方向 |
| `check_window_left` | `STRING` | 窗口左边日期 |
| `qty` | `DOUBLE` | 数量 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
