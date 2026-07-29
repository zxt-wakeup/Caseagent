# alg_prd.dwd_algo_takeout_forecast_di

## 来源任务
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `ts_store_code` | `STRING` | 门店CODE |
| `store_name` | `STRING` | 门店名称 |
| `type` | `STRING` | 业务类型 |
| `forecast_date` | `STRING` | 预测时间 |
| `date_attribute` | `INT` | 日期属性,1:高峰,2:低峰 |
| `forecast_order` | `DOUBLE` | 预测订单数 |
| `forecast_turnover` | `DOUBLE` | 预测营业额 |
| `average_unit_price` | `DOUBLE` | 门店单均价 |
| `average_type_price` | `DOUBLE` | 业务单均价 |
| `work_time` | `STRING` | 营业时间 |
| `business_hours` | `DOUBLE` | 营业时长 |
| `forecast_order_platform` | `STRING` | 不同平台订单预测 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
