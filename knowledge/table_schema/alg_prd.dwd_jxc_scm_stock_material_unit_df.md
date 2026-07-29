# alg_prd.dwd_jxc_scm_stock_material_unit_df

## 来源任务
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi_wg.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/dwd_gyl_real_order_id_hi.sql`
- `knowledge/code/dwd_gyl_real_order_owid_hi.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 基本单位code |
| `material_base_unit_name` | `STRING` | 基本单位名称 |
| `material_unit_code` | `STRING` | 物料单位code |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `unit_denominator` | `STRING` | 分母 |
| `unit_molecule` | `STRING` | 分子 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
