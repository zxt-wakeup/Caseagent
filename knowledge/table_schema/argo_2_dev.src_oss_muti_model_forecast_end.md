<!-- generated-from-code-ddl -->
# `argo_2_dev.src_oss_muti_model_forecast_end`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/高低峰销量对比.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `anchor_ds` | `STRING` |  |
| `target_ds` | `STRING` |  |
| `store_code` | `STRING` |  |
| `dish_unicode` | `STRING` |  |
| `model_pred` | `DOUBLE` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
