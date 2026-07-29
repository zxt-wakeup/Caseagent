# argo_2.ads_material_configuration_monitor_df

## 来源任务
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_supply_chain_index_monitor_df.sql`
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`
- `knowledge/code/de_feishu_supply_monitor_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务日期 |
| `change_time` | `DATETIME` | 变更时间 |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `change_amount` | `DOUBLE` | 变更数量 |
| `old_amount` | `DOUBLE` | 变更前数量 |
| `change_accu_ratio` | `DOUBLE` | 盘点准确率 |
| `warning` | `INT` | 是否告警 |
| `band` | `STRING` | 利润band |
| `calc_date` | `STRING` | 统计日期 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
