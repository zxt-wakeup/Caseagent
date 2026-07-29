# argo_2.src_jxc_scm_open_goods_shop_material_df

## 来源任务
- `knowledge/code/ads_algo_freq_store_category_detail_df.sql`
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/src_jxc_scm_open_goods_shop_material_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` |  |
| `last_modify_time` | `DATETIME` |  |
| `black_list_status` | `BIGINT` |  |
| `open_goods_status` | `BIGINT` |  |
| `deleted` | `BIGINT` |  |
| `stock_days` | `BIGINT` |  |
| `shuhai_logistics_open_status` | `BIGINT` |  |
| `direct_delivery_open_status` | `BIGINT` |  |
| `work_time` | `DECIMAL(38,18)` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
