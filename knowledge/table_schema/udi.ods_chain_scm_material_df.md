# udi.ods_chain_scm_material_df

## 来源任务
- `knowledge/code/dwd_jxc_material_grading_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `corp_code` | `STRING` |  |
| `customer_code` | `STRING` |  |
| `spu_code` | `STRING` |  |
| `spu_type` | `STRING` |  |
| `sku_code` | `STRING` |  |
| `sku_name` | `STRING` |  |
| `sku_name_py_full` | `STRING` |  |
| `sku_name_py_short` | `STRING` |  |
| `sku_type` | `STRING` |  |
| `category_third_id` | `STRING` |  |
| `unit_name` | `STRING` |  |
| `unit_code` | `STRING` |  |
| `base_unit_code` | `STRING` |  |
| `base_unit_name` | `STRING` |  |
| `sku_extend_properties` | `STRING` |  |
| `sku_properties` | `STRING` |  |
| `sku_specs` | `STRING` |  |
| `conversion_value` | `STRING` |  |
| `conversion_numerator` | `BIGINT` |  |
| `conversion_denominatr` | `BIGINT` |  |
| `source_code` | `STRING` |  |
| `sap_code` | `STRING` |  |
| `product_owner_type` | `BIGINT` |  |
| `product_owner_code` | `STRING` |  |
| `creator` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` |  |
| `last_modify_time` | `DATETIME` |  |
| `fixed_assets_flag` | `STRING` |  |
| `check_rule1` | `STRING` |  |
| `check_rule2` | `STRING` |  |
| `standard_desc` | `STRING` |  |
| `storage_mode_label` | `STRING` |  |
| `task_config_status` | `STRING` | 是否可加入智能物料 0：否，1：是 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
