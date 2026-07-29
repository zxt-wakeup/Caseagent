# alg_prd.ads_forecast_table_evaluation_di

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_store_transfer_time_ratio_hf.sql`
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 主键 |
| `store_code` | `STRING` | 门店ID |
| `time_region` | `STRING` | 工作时段 |
| `forecast_qty` | `BIGINT` | 预测桌数 |
| `real_qty` | `BIGINT` | 实际桌数 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |
| `model_name` | `STRING` | 模型 |
| `adb_time` | `STRING` |  |
| `data_time` | `DATETIME` | 业务日期 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `calc_log` | `STRING` | 日志 |
| `ds` | `STRING` |  |
| `model` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `model` | `STRING` |  |
