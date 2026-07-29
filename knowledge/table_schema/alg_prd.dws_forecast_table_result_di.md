# alg_prd.dws_forecast_table_result_di

## 来源任务
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID（主键） |
| `time_region` | `STRING` | 工作时段 |
| `forecast_date` | `STRING` | 预测日 |
| `forecast_qty` | `BIGINT` | 预测桌数 |
| `calc_log` | `STRING` | 预测日志 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
