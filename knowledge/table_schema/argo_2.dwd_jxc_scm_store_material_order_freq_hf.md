# argo_2.dwd_jxc_scm_store_material_order_freq_hf

## 来源任务
- `knowledge/code/ads_algo_freq_store_category_detail_df.sql`
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_feishu_remake_hf.sql`
- `knowledge/code/dws_algo_day_diff_df.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料编码 |
| `order_date_source` | `STRING` | 开货日期来源 1：门店，2：运营-门店，3：运营-分类，4：运营-物料 |
| `order_date` | `STRING` | 门店物料开货日期 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
