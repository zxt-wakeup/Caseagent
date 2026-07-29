# argo_2.dwd_jxc_table_sales_deviation_analysis_df

## 来源任务
- `knowledge/code/ads_jxc_table_sales_analysis_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_table_sales_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `adb_date` | `STRING` | 业务日期 |
| `date_attribute` | `STRING` | 日期属性（高峰/低峰） |
| `today_table_qty` | `STRING` | 今日桌数 |
| `history_avg_table_qty` | `STRING` | 历史同期平均桌数 |
| `today_sales_deviation_rate` | `STRING` | 销售偏差率（今日/历史平均） |
| `today_sales_growth_rate` | `STRING` | 销售增长率（(今日-历史)/历史） |
| `history_avg_table_qty_after` | `STRING` | 本时段后历史同期平均桌数 |
| `forecast_table_after_hour_quantity` | `STRING` | 本时段后预测桌数 |
| `forecast_today_table_qty` | `STRING` | 预测桌数 |
| `etl_time` | `DATETIME` | ETL处理时间 |
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
