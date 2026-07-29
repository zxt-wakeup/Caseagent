# alg_prd.dwd_forecast_table_model_di

## 来源任务
- `knowledge/code/ads_delivery_split_result_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID（主键） |
| `time_region` | `STRING` | 工作时段 |
| `forecast_date` | `STRING` | 预测日 |
| `forecast_qty` | `BIGINT` | 实际桌数 |
| `calc_log` | `STRING` | 预测日志 |
| `version` | `STRING` | 版本号 |
| `ds` | `STRING` |  |
| `source` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `source` | `STRING` |  |
