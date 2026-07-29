# udi.ods_chain_scm_material_category_rel_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_shelflife_rel_df.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_material_grading_df.sql`
- `knowledge/code/dwd_sap_inventory_deal_mi.py`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dwd_stock_opengoods_signfor_hi.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`
- `knowledge/code/dws_chain_scm_material_change_stat_percentiles_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料编码 |
| `category_id` | `STRING` |  |
| `category_name` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` |  |
| `last_modify_time` | `DATETIME` |  |
| `etl_flag` | `STRING` |  |
| `etl_date` | `STRING` |  |
| `etl_time` | `DATETIME` |  |
| `parent_category_id` | `STRING` | 父级分类id |
| `parent_category_name` | `STRING` | 父级分类名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
