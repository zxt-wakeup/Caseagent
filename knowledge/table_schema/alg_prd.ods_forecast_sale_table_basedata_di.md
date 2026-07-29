# alg_prd.ods_forecast_sale_table_basedata_di

## 来源任务
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码_public |
| `busi_date` | `STRING` | 营业日期_public |
| `time_region` | `STRING` | 开台时段/工作时段_public |
| `buss_income_total` | `DOUBLE` | 营业收入_sale |
| `real_qty` | `BIGINT` | 实际桌数_table |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
