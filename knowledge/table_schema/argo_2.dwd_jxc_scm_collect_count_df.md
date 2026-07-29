# argo_2.dwd_jxc_scm_collect_count_df

## 来源任务
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料code |
| `unit_name` | `STRING` | 单位名称 |
| `unit_code` | `STRING` | 单位名称 |
| `unit_denominator` | `STRING` | 分母 |
| `unit_molecule` | `STRING` | 分子 |
| `base_unit_name` | `STRING` | 物料基本单位名称 |
| `base_unit_code` | `STRING` | 物料基本单位code |
| `collect_count` | `STRING` | 领用次数 |
| `create_time` | `STRING` | 上次开货时间 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
