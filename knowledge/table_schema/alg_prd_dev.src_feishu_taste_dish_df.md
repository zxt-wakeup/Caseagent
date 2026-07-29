<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_feishu_taste_dish_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/点菜明细.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dish_small_category` | `STRING` | 子类名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name_pad` | `STRING` | 菜品名称(门店pad显示名称) |
| `dish_name` | `STRING` | 菜品名称(系统统一名称) |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
