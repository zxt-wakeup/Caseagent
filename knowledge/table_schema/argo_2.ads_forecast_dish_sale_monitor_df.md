# argo_2.ads_forecast_dish_sale_monitor_df

## 来源任务
- `knowledge/code/ads_forecast_dish_sale_monitor_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `forecast_qty` | `DOUBLE` | 预测销量 |
| `real_qty` | `DOUBLE` | 实际销量 |
| `abs_deviation` | `DOUBLE` | 绝对偏差 |
| `deviation_rate` | `DOUBLE` | 偏差率 |
| `positive_badcase` | `INT` | 正向badcase（预测偏高且超阈值） |
| `negative_badcase` | `INT` | 负向badcase（预测偏低且超阈值） |
| `warning` | `INT` | 综合badcase（正向或负向） |
| `etl_time` | `STRING` | ETL时间（格式yyyymmdd） |
| `band` | `STRING` | 利润band |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
