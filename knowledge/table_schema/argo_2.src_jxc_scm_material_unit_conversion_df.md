# argo_2.src_jxc_scm_material_unit_conversion_df

## 来源任务
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/src_jxc_scm_material_unit_conversion_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `material_code` | `STRING` |  |
| `material_name` | `STRING` |  |
| `material_base_unit_code` | `STRING` |  |
| `material_base_unit_name` | `STRING` |  |
| `material_unit_code` | `STRING` |  |
| `material_unit_name` | `STRING` |  |
| `unit_denominator` | `STRING` |  |
| `unit_molecule` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
