# argo_2.ads_gq_rate_monitor_df

## 来源任务
- `knowledge/code/ads_gq_rate_monitor_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `start_date` | `STRING` | 数据写入时间 |
| `dimension` | `STRING` | 维度类型：门店维度/门店+菜品维度 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `recent_gq_qty` | `DOUBLE` | 近7天沽清数量 |
| `recent_ql_qty` | `DOUBLE` | 近7天销售数量 |
| `previous_gq_qty` | `DOUBLE` | 前7天沽清数量 |
| `previous_ql_qty` | `DOUBLE` | 前7天销售数量 |
| `recent_gq_rate` | `DECIMAL(10,4)` | 近7天沽清率 = recent_gq_qty/recent_ql_qty |
| `previous_gq_rate` | `DECIMAL(10,4)` | 前7天沽清率 = previous_gq_qty/previous_ql_qty |
| `gq_rate_change` | `DECIMAL(10,4)` | 沽清率绝对变化 = recent_gq_rate - previous_gq_rate |
| `gq_rate_change_pct` | `DECIMAL(10,4)` | 沽清率相对变化率 = recent_gq_rate/previous_gq_rate - 1 |
| `threshold_pct` | `DECIMAL(10,4)` | 预警阈值（配置参数） |
| `warning` | `INT` | 预警标记：1=沽清率上升超过阈值，0=正常 |
| `band` | `STRING` | 利润band |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
