# argo_2.ads_acceptance_rate_warning_df

## 来源任务
- `knowledge/code/ads_acceptance_rate_warning_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `stat_date` | `STRING` | 统计日期（今天） |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `total_recommendation_qty` | `DOUBLE` | 推荐总量 |
| `total_store_operation_adoption` | `DOUBLE` | 门店采纳运营总量 |
| `current_acceptance_rate` | `DECIMAL(10,4)` | 本周采纳率 |
| `last_acceptance_rate` | `DECIMAL(10,4)` | 上周采纳率 |
| `acceptance_rate_change` | `DECIMAL(10,4)` | 采纳率变化（本周-上周） |
| `warning` | `INT` | 预警标记（1=提升超过阈值） |
| `threshold_pct` | `DECIMAL(10,4)` | 预警阈值 |
| `etl_time` | `STRING` | ETL时间（格式yyyymmdd） |
| `band` | `STRING` | 利润band |
| `ds` | `STRING` | 分区日期，格式yyyymmdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期，格式yyyymmdd |
