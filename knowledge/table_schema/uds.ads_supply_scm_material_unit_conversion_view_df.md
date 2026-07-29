# uds.ads_supply_scm_material_unit_conversion_view_df

## 来源任务
- `knowledge/code/dwd_sap_inventory_deal_mi.py`
- `knowledge/code/dws_chain_scm_material_change_stat_percentiles_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 基本单位code |
| `material_unit_code` | `STRING` | 物料单位code |
| `unit_denominator` | `STRING` | 分母 |
| `unit_molecule` | `STRING` | 分子 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
