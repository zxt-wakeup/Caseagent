# argo_2.ads_turnover_monitor_df

## 来源任务
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `stat_date` | `STRING` | 统计日期（最近一天） |
| `dimension` | `STRING` | 监控维度 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `category_code` | `STRING` | 品类编码 |
| `category_name` | `STRING` | 品类名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `recent_turnover_days` | `DECIMAL(10,4)` | 最近一天周转天数 |
| `history_turnover_days` | `DECIMAL(10,4)` | 历史7天周转天数 |
| `change_rate` | `DECIMAL(10,4)` | 波动率（绝对值） |
| `threshold_pct` | `DECIMAL(10,4)` | 预警阈值 |
| `warning` | `INT` | 预警标记（1=波动超阈值） |
| `etl_time` | `STRING` | 数据写入时间 |
| `band` | `STRING` | 利润band |
| `total_inventory` | `DOUBLE` | 累计库存 |
| `total_sales` | `DOUBLE` | 累计销售 |
| `history_inventory` | `DOUBLE` | 累计库存 |
| `history_total_sales` | `DOUBLE` | 累计销售 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
