# argo_2.dws_chain_scm_material_change_record_df

## 来源任务
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`
- `knowledge/code/dws_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_change_stat_percentiles_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | data_id |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_unit_name` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `material_replace_code` | `STRING` | 物料集编码 |
| `busi_date` | `STRING` | 业务日期 |
| `change_type` | `STRING` | 变化类型 |
| `change_amount` | `DOUBLE` | 数量 |
| `new_amount` | `DOUBLE` | 变更后数量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
