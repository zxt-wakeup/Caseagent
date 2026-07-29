# argo_2.src_jxc_scm_material_group_df

## 来源任务
- `knowledge/code/ads_algo_freq_store_category_detail_df.sql`
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/src_jxc_scm_material_group_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `group_code` | `STRING` |  |
| `group_name` | `STRING` |  |
| `dish_type` | `STRING` |  |
| `material_type` | `STRING` |  |
| `material_unit` | `STRING` |  |
| `material_unit_name` | `STRING` |  |
| `dr` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `modifier` | `STRING` |  |
| `modify_time` | `DATETIME` |  |
| `replace_status` | `BIGINT` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
