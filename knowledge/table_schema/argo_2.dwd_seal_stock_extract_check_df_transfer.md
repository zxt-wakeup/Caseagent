# argo_2.dwd_seal_stock_extract_check_df_transfer

## 来源任务
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_seal_stock_extract_check_df_transfer.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 主键 |
| `bussiness_type` | `STRING` | 是否直送 |
| `source_code` | `STRING` | 蜀海sku |
| `status` | `STRING` | 状态码 |
| `version` | `STRING` | 版本号 |
| `check_status` | `STRING` | 核查状态 |
| `recommend` | `STRING` | 最终值 |
| `recommend_unit` | `STRING` | 推荐单位 |
| `deliver_date` | `STRING` | 预计交货日期 |
| `primary_cause` | `STRING` | 一级原因 |
| `secondary_cause` | `STRING` | 二级原因 |
| `is_sell_out` | `STRING` | 是否售罄 |
| `notes` | `STRING` | 备注 |
| `check_result` | `STRING` | 核查结果 |
| `sheet_token` | `STRING` |  |
| `sheet_id` | `STRING` |  |
| `ds` | `STRING` |  |
| `type` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
