<!-- generated-from-code-ddl -->
# `alg_prd_dev.day_high_low_peaks`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/day_high_low_peaks.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `date_time` | `STRING` | 日历日期 |
| `is_working_day` | `STRING` | 0低峰1高峰2节假日 |

## 分区

DDL 中未声明分区字段。
