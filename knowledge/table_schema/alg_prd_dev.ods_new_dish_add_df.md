<!-- generated-from-code-ddl -->
# `alg_prd_dev.ods_new_dish_add_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/笔记.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` |  |
| `store_name` | `STRING` |  |
| `dish_code` | `STRING` |  |
| `dish_unicode` | `STRING` |  |
| `dish_name` | `STRING` |  |
| `sx_effect_time` | `STRING` |  |
| `dish_type_children_code` | `STRING` |  |
| `dish_type_children_name` | `STRING` |  |
| `area_city_name` | `STRING` |  |
| `area_city_id` | `STRING` |  |
| `pro_name` | `STRING` |  |
| `pro_id` | `STRING` |  |
| `day_of_week` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
