<!-- generated-from-code-ddl -->
# `alg_prd.ads_aggregate_put_in_foundation_di_base_time_period`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/参考门店历史投放重构0717.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` |  |
| `store_name` | `STRING` |  |
| `day_category` | `STRING` | 日类型跟模板012一致 |
| `time_slot` | `STRING` | 投放时段 |
| `combined_value` | `STRING` | 整体投放时段 |
| `capacity` | `STRING` | 桌型 |
| `xs_tfl_recommend` | `STRING` | 投放量推荐 |
| `total_table` | `STRING` | 该桌型总数 |
| `daytype` | `STRING` | 日期类型 |
| `last_day1` | `STRING` | 上次投放日 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
