# argo_2.dwd_jxc_material_grading_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_authenticity_inventory_details_df.sql`
- `knowledge/code/ads_argo_incomplete_inventory_details_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_material_grading_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `category_id` | `STRING` | 二级编码 |
| `category_name` | `STRING` | 二级名称 |
| `parent_category_id` | `STRING` | 一级编码 |
| `parent_category_name` | `STRING` | 一级名称 |
| `storage_mode_label` | `STRING` | 温层 |
| `sku_code` | `STRING` | sku编码 |
| `unit_code` | `STRING` | 单位编码 |
| `area` | `STRING` | 大仓 |
| `store_name` | `STRING` | 门店 |
| `unit_name` | `STRING` | 单位名称 |
| `task_config_status` | `STRING` | 是否可加入智能物料 0：否，1：是 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
