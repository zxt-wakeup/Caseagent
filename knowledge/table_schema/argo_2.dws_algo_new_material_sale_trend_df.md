# argo_2.dws_algo_new_material_sale_trend_df

## 来源任务
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`
- `knowledge/code/dws_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dws_chain_scm_material_change_stat_percentiles_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `is_type` | `STRING` | 新品标识 |
| `sale_quantity` | `DOUBLE` | 昨日销量 |
| `rate` | `DOUBLE` | 上涨趋势 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
