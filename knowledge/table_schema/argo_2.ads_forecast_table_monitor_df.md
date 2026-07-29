# argo_2.ads_forecast_table_monitor_df

## 来源任务
- `knowledge/code/ads_forecast_table_monitor_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_time` | `DATETIME` | 统计日期 |
| `store_code` | `STRING` | 门店ID |
| `store_name` | `STRING` | 店铺名称 |
| `forecast_qty` | `DOUBLE` | 预测数量 |
| `real_qty` | `DOUBLE` | 实际数量 |
| `pdr` | `DOUBLE` | 正向偏差率 |
| `ndr` | `DOUBLE` | 负向偏差率 |
| `ddr` | `DOUBLE` | 绝对值偏差率 |
| `warning` | `INT` | 是否告警 |
| `calc_date` | `STRING` | 统计日期 |
| `band` | `STRING` | 利润band |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
