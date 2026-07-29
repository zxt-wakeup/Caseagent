# argo_2.ads_jxc_table_sales_analysis_df

## 来源任务
- `knowledge/code/ads_jxc_secondary_replenishment_notice.py`
- `knowledge/code/ads_jxc_table_sales_analysis_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `version` | `STRING` | 数据版本日期，格式yyyymmdd |
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `today_table_qty` | `STRING` | 当日桌数 |
| `forecast_today_table_qty` | `STRING` | 当日预测桌数 |
| `today_sales_deviation_rate` | `STRING` | 销售偏差率（今日/历史平均） |
| `history_table_analysis_data` | `STRING` | 其他数据 |
| `ds` | `STRING` | 业务日期分区，格式yyyymmdd，对应数据所属日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期分区，格式yyyymmdd，对应数据所属日期 |
