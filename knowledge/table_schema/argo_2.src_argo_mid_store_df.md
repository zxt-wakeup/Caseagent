# argo_2.src_argo_mid_store_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_authenticity_inventory_details_df.sql`
- `knowledge/code/ads_argo_collect_discard_details_df.sql`
- `knowledge/code/ads_argo_incomplete_inventory_details_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_table_sales_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_takeout_material_dish_history_cumulative_record_hf.sql`
- `knowledge/code/dwd_jxc_takeout_material_dish_sales_realtime_record_hf.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`
- `knowledge/code/src_argo_mid_store_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `mid_operation` | `STRING` | 中台运营 |
| `promo_batch` | `STRING` | 推广批次 |
| `take_date` | `STRING` | 接管日期 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
