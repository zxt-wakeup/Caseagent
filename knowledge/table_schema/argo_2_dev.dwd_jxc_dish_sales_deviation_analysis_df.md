<!-- generated-from-code-ddl -->
# `argo_2_dev.dwd_jxc_dish_sales_deviation_analysis_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `adb_date` | `STRING` | 业务日期 |
| `date_attribute` | `STRING` | 日期属性（高峰/低峰） |
| `today_sales_quantity` | `STRING` | 今日销售数量 |
| `history_avg_sales_quantity` | `STRING` | 历史同期平均销售数量 |
| `today_sales_deviation_rate` | `STRING` | 销售偏差率（今日/历史平均） |
| `today_sales_growth_rate` | `STRING` | 销售增长率（(今日-历史)/历史） |
| `history_avg_sales_quantity_after` | `STRING` | 本时段后历史同期平均销售数量 |
| `forecast_sales_after_hour_quantity` | `STRING` | 本时段后预测销售数量 |
| `forecast_today_sales_quantity` | `STRING` | 预测销售数量 |
| `today_avg_table_sales` | `STRING` | 今日桌均销量 |
| `history_avg_table_sales` | `STRING` | 历史桌均销量 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
