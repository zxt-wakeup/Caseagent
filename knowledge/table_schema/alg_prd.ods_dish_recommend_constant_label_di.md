<!-- generated-from-code-ddl -->
# `alg_prd.ods_dish_recommend_constant_label_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/菜品推荐建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `label_code` | `STRING` | 标签id |
| `activity_name` | `STRING` | 活动名称 |
| `activity_start_time` | `STRING` | 活动开始时间 |
| `activity_end_time` | `STRING` | 活动结束时间 |
| `label_name` | `STRING` | 标签名称 |
| `billing_rules` | `STRING` | 账单规则* |
| `order_rules` | `STRING` | 排序规则 |
| `dish_num` | `INT` | 菜品数量* |
| `dish_type_parent_code` | `STRING` | 菜品分类* |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
