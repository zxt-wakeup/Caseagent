# alg_prd.ads_forecast_table_evaluation_all_di

## 来源任务
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_forecast_table_monitor_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`
- `knowledge/code/forecast_table_20.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 主键 |
| `store_code` | `STRING` | 门店ID |
| `time_region` | `STRING` | 工作时段 |
| `forecast_qty` | `BIGINT` | 预测桌数 |
| `real_qty` | `BIGINT` | 实际桌数 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `model_name` | `STRING` | 模型 |
| `adb_time` | `STRING` |  |
| `data_time` | `DATETIME` | 业务日期 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `calc_log` | `STRING` | 日志 |
| `calc_date` | `STRING` | 计算日 |
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
| `calc_date_t` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
| `calc_date_t` | `STRING` |  |
