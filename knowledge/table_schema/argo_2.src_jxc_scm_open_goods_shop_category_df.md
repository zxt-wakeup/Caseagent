# argo_2.src_jxc_scm_open_goods_shop_category_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/src_jxc_scm_open_goods_shop_category_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` |  |
| `shop_name` | `STRING` |  |
| `category_id` | `STRING` |  |
| `category_name` | `STRING` |  |
| `parent_category_id` | `STRING` |  |
| `parent_category_name` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` |  |
| `last_modify_time` | `DATETIME` |  |
| `deleted` | `BIGINT` |  |
| `stock_days` | `BIGINT` |  |
| `type` | `BIGINT` |  |
| `work_time` | `DECIMAL(38,18)` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
