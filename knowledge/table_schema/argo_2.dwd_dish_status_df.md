# argo_2.dwd_dish_status_df

## 来源任务
- `knowledge/code/ads_acceptance_rate_warning_df.sql`
- `knowledge/code/ads_algo_notin_freq_in_yyconf_df.sql`
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_dish_data_aggregate_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_agg_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_08_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `is_sale` | `STRING` | 是否在售 |
| `is_delete` | `STRING` | 是否删除 |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
