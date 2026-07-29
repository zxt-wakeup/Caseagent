<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ads_forecast_sale_table_calssify_evaluation_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `time_region` | `STRING` | 开台时段 |
| `adb_time` | `STRING` | 业务日期 |
| `data_time` | `DATETIME` | 数据时间 |
| `forecast_sale` | `DOUBLE` | 预测销售额 |
| `real_sale` | `DOUBLE` | 实际销售额 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `model_name` | `STRING` | 模型名称 |
| `type` | `STRING` | 业务类型 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `data_id` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
| `mhy` | `STRING` | 形态 |
