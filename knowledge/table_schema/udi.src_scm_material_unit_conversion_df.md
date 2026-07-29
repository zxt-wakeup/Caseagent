# udi.src_scm_material_unit_conversion_df

## 来源任务
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dwd_jxc_scm_material_unit_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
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
