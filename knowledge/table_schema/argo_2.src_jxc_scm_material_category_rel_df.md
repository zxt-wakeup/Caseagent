# argo_2.src_jxc_scm_material_category_rel_df

## 来源任务
- `knowledge/code/ads_algo_freq_store_category_detail_df.sql`
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_material_grading_wi_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/src_jxc_scm_material_category_rel_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` |  |
| `category_id` | `STRING` |  |
| `category_name` | `STRING` |  |
| `parent_category_id` | `STRING` |  |
| `parent_category_name` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` |  |
| `last_modify_time` | `DATETIME` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
