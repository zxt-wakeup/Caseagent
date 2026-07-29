# argo_2.src_scm_material_configuration_item_df

## 来源任务
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_authenticity_inventory_details_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/ads_argo_turnove_days_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_ultra_short_shelf_life_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/src_scm_material_configuration_item_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `material_code` | `STRING` |  |
| `config_type` | `STRING` |  |
| `config_value` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `modifier` | `STRING` |  |
| `modify_time` | `DATETIME` |  |
| `dr` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
