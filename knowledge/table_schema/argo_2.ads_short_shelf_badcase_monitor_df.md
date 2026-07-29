# argo_2.ads_short_shelf_badcase_monitor_df

## 来源任务
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `calc_date` | `STRING` | 计算日期（yyyyMMdd） |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `predict_order` | `DOUBLE` | 预测订单量 |
| `actual_order` | `DOUBLE` | 实际订单量 |
| `abs_diff` | `DOUBLE` | 绝对偏差 |
| `deviation_rate` | `DOUBLE` | 偏差率 |
| `positive_badcase` | `INT` | 正向badcase（预测偏高） |
| `negative_badcase` | `INT` | 负向badcase（预测偏低） |
| `warning` | `INT` | 是否预警 |
| `etl_time` | `STRING` | 数据写入时间 |
| `band` | `STRING` | 利润band |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
