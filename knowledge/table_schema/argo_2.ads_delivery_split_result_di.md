# argo_2.ads_delivery_split_result_di

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_delivery_split_result_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `row_type` | `STRING` | 行类型：01_ratio_summary/02_forecast_detail |
| `pos_store_id` | `STRING` | pos门店编码 |
| `store_code` | `STRING` | 门店编码 |
| `stat_ds` | `STRING` | 统计日期yyyymmdd |
| `forecast_date` | `STRING` | 预测目标日期yyyymmdd |
| `peak_day_type` | `STRING` | 高低峰日类型：高峰日/低峰日 |
| `is_peak_weekday` | `BIGINT` | 是否周五周六周日：1是0否 |
| `is_holiday` | `BIGINT` | 是否节假日：1是0否 |
| `is_peak_day` | `BIGINT` | 是否特殊高峰标签：1是0否 |
| `day_forecast_table_qty` | `DECIMAL(20,4)` | day时段预测桌数 |
| `night_forecast_table_qty` | `DECIMAL(20,4)` | night时段预测桌数 |
| `first_forecast_table_qty` | `DECIMAL(20,4)` | first时段预测桌数 |
| `second_forecast_table_qty` | `DECIMAL(20,4)` | second时段预测桌数 |
| `total_forecast_table_qty` | `DECIMAL(20,4)` | 总预测桌数 |
| `first_delivery_forecast_qty_ratio` | `DECIMAL(20,4)` | 1配比例 |
| `second_delivery_forecast_qty_ratio` | `DECIMAL(20,4)` | 2配比例 |
| `peak_day_first_avg_ratio` | `DECIMAL(20,4)` | 高峰日first平均占比 |
| `peak_day_second_avg_ratio` | `DECIMAL(20,4)` | 高峰日second平均占比 |
| `peak_day_night_avg_ratio` | `DECIMAL(20,4)` | 高峰日night平均占比 |
| `low_day_first_avg_ratio` | `DECIMAL(20,4)` | 低峰日first平均占比 |
| `low_day_second_avg_ratio` | `DECIMAL(20,4)` | 低峰日second平均占比 |
| `low_day_night_avg_ratio` | `DECIMAL(20,4)` | 低峰日night平均占比 |
| `peak_day_first_day_inner_avg_ratio` | `DECIMAL(20,4)` | 高峰日day内first平均占比 |
| `peak_day_second_day_inner_avg_ratio` | `DECIMAL(20,4)` | 高峰日day内second平均占比 |
| `low_day_first_day_inner_avg_ratio` | `DECIMAL(20,4)` | 低峰日day内first平均占比 |
| `low_day_second_day_inner_avg_ratio` | `DECIMAL(20,4)` | 低峰日day内second平均占比 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
