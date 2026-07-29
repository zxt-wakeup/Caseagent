<!-- generated-from-code-ddl -->
# `alg_prd.dwd_store_tk_dish_qty_log_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/外卖预测数据探索.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` |  |
| `dish_code` | `STRING` |  |
| `dish_unicode` | `STRING` |  |
| `adb_time` | `STRING` |  |
| `qty` | `DOUBLE` |  |
| `calc_log` | `STRING` |  |
| `version` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
