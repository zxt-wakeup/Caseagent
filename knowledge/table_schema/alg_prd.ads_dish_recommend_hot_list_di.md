<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_recommend_hot_list_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/菜品推荐建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `list_code` | `STRING` | 榜单id |
| `list_name` | `STRING` | 榜单名称 |
| `store_code` | `STRING` | 门店编码 |
| `dish_unicode` | `STRING` | 菜品编码 |
| `sales_qty` | `DOUBLE` | 菜品销量 |
| `adb_time` | `STRING` | 业务时间 |
| `etl_time` | `STRING` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
