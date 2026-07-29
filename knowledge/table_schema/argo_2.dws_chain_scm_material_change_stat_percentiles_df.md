# argo_2.dws_chain_scm_material_change_stat_percentiles_df

## 来源任务
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`
- `knowledge/code/dws_chain_scm_material_change_stat_percentiles_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` |  |
| `store_name` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_name` | `STRING` |  |
| `category_name` | `STRING` |  |
| `change_cnt` | `INT` |  |
| `sale_quantity_max` | `DOUBLE` |  |
| `sale_quantity_avg` | `DOUBLE` |  |
| `median_q2` | `DOUBLE` |  |
| `upper_quartile_q3` | `DOUBLE` |  |
| `upper_quartile_90` | `DOUBLE` |  |
| `upper_whisker` | `DOUBLE` |  |
| `sales_threshold_1` | `DOUBLE` |  |
| `sales_threshold_2` | `DOUBLE` |  |
| `is_new` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
