# alg_prd.ads_forecast_table_holiday_di

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_time` | `STRING` | 业务日期 |
| `store_code` | `STRING` | 门店ID |
| `is_holiday_all` | `STRING` | 是否节假日预测 |
| `is_calendar_type_name` | `STRING` | 节假日类型名称 |
| `is_calendar_day` | `STRING` | 节假日第几天 |
| `is_calendar_period` | `STRING` | 节假日区间 |
| `is_calendar_type` | `STRING` | 节假日类型 |
| `gf_real_qty` | `STRING` | 高峰桌数 |
| `df_real_qty` | `STRING` | 低峰桌数 |
| `gf_ro` | `STRING` | 高峰系数 |
| `df_ro` | `STRING` | 低峰系数 |
| `gf_qty` | `STRING` | 高峰系数桌数 |
| `df_qty` | `STRING` | 低峰系数桌数 |
| `forecast_qty` | `STRING` | 预测桌数 |
| `real_qty` | `STRING` | 实际桌数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
