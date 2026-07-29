<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_pot_dish_sale_dev1110`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/口味数据销量取数.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `dish_name` | `STRING` | 菜品名称 |
| `practice` | `STRING` | 口味类型 |
| `quantity` | `STRING` | 口味销量 |
| `pos_store_id` | `STRING` | 门店id |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
