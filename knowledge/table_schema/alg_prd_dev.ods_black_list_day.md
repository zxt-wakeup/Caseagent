<!-- generated-from-code-ddl -->
# `alg_prd_dev.ods_black_list_day`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/black_list.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `category` | `STRING` | 分类 |
| `dish_code` | `STRING` | 菜品ID |
| `type` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `source` | `STRING` |  |
