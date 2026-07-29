<!-- generated-from-code-ddl -->
# `alg_prd_dev.sg_jjr_xs_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/日常预测通告.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `holiday_type` | `STRING` | 节假日编码 |
| `holiday_name` | `STRING` | 节假日名称 |
| `wkke_0` | `DOUBLE` | 周中系数 |
| `wkke_1` | `DOUBLE` | 周末系数 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
