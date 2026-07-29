# argo_2.ods_sealstock_gyl_t_customer_product_rel_hf

## 来源任务
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_jxc_material_grading_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`
- `knowledge/code/ods_sealstock_gyl_t_customer_product_rel_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `corp_code` | `STRING` | 租户编码 |
| `customer_code` | `STRING` | 客户编码 |
| `source_code` | `STRING` | gaia系统的商品编码 |
| `sku_code` | `STRING` | sku编码 |
| `spu_code` | `STRING` | 商品spu编码 |
| `storage_type` | `STRING` | 分库类型 |
| `storage_code` | `BIGINT` | 分库编码 |
| `is_default` | `STRING` | 是否通用(1:通用,0:个性化) |
| `min_quantity` | `DECIMAL(38,18)` | 最小起订量 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `DATETIME` | 最后修改时间 |
| `status` | `BIGINT` | 状态:1有效,0无效 |
| `category_third_id` | `STRING` | 商品三级分类id |
| `sku_name` | `STRING` | sku名称 |
| `sku_type` | `BIGINT` | 商品类型1:自营,2带仓 |
| `sap_code` | `STRING` | sap编码 |
| `unit_name` | `STRING` | 单位名称 |
| `unit_code` | `STRING` | 单位编码 |
| `sku_specs` | `STRING` | 商品规格 |
| `sku_name_py_full` | `STRING` | sku名称拼音全拼 |
| `sku_name_py_short` | `STRING` | sku名称拼音简拼 |
| `business_type` | `STRING` | 业务类型：ZS/FZS |
| `tag` | `BIGINT` | 标签，0默认，1员工餐无效，2员工餐有效 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `min_quantity_type` | `BIGINT` | 起订类型（1 最小起订数量，2 倍数起订数量） |
| `limit_quantity_day` | `DECIMAL(38,18)` | 每天限购数量 |
| `limit_quantity_end_date` | `DATETIME` | 限购失效日期 |
| `gyl_create_time` | `DATETIME` | 创建时间 |
| `gyl_update_time` | `DATETIME` | 更新时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
