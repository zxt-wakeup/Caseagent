# argo_2.dwd_algo_table_forecast_day_di

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/dwd_algo_table_forecast_day_di.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `shop_id` | `STRING` | 运营自建ID |
| `brand_name` | `STRING` | 品牌名称 |
| `forecast_date` | `STRING` | 预测时间 |
| `forecast_qty` | `DOUBLE` | 预测桌数 |
| `forecas_strategy` | `STRING` | 预测策略 |
| `algo_version` | `STRING` | 算法版本 |
| `pos_store_id` | `STRING` | POS门店ID |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
