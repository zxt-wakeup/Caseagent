<!-- generated-from-code-ddl -->
# `uat.ads_openstore_notin_orderfreq_test`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/算法推送店物料种类总数.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos的门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `category_id` | `STRING` | 类别编码 |
| `category_name` | `STRING` | 类别描述 |
| `parent_category_id` | `STRING` | 父项类别编码 |
| `parent_category_name` | `STRING` | 父项类别描述（冷冻、常温...） |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
