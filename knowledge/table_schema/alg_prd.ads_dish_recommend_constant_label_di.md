<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_recommend_constant_label_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/菜品推荐建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `label_code` | `STRING` | 标签id |
| `label_name` | `STRING` | 标签名称 |
| `mbr_id` | `STRING` | 会员id |
| `dish_unicode` | `STRING` | 菜品编码 |
| `sales_qty` | `DOUBLE` | 菜品销量 |
| `adb_time` | `STRING` | 业务时间 |
| `etl_time` | `STRING` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
