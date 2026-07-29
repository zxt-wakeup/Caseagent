<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_alg_dish_recommend_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/点菜明细.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mbr_id` | `STRING` | 会员id |
| `mbr_label` | `STRING` | 人群标签 |
| `dish_rank` | `STRING` | 菜品推荐列表 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
