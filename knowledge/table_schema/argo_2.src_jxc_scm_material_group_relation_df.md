# argo_2.src_jxc_scm_material_group_relation_df

## 来源任务
- `knowledge/code/ads_algo_freq_store_category_detail_df.sql`
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_shelflife_rel_df.sql`
- `knowledge/code/ads_small_scm_should_inventory_bi_di.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df.sql`
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/dwd_scm_inventory_replace_hf.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dwd_stock_opengoods_ontheway_material_replace_hf.sql`
- `knowledge/code/dws_chain_scm_material_change_record_08_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`
- `knowledge/code/src_jxc_scm_material_group_relation_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | id |
| `material_group_id` | `BIGINT` | 物料集id |
| `material_id` | `BIGINT` | 物料id |
| `sap_unit_name` | `STRING` | sap单位名称 |
| `sap_unit_code` | `STRING` | sap单位编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `conversion_scale` | `DECIMAL(38,18)` | 转换规模 |
| `order_num` | `BIGINT` |  |
| `dr` | `STRING` |  |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `modifier` | `STRING` | 修改人 |
| `modify_time` | `DATETIME` | 修改时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
