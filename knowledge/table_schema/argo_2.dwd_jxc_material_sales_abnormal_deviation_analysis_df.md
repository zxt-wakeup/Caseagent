# argo_2.dwd_jxc_material_sales_abnormal_deviation_analysis_df

## 来源任务
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `inventory_gap` | `STRING` | 盘差缺口数量 |
| `return_gap` | `STRING` | 退货缺口数量 |
| `transfer_gap` | `STRING` | 调拨缺口数量 |
| `consumption_gap` | `STRING` | 领用缺口数量 |
| `discard_gap` | `STRING` | 废弃缺口数量 |
| `bc_return_gap` | `STRING` | 跨主体调拨缺口数量 |
| `total_abnormal_gap` | `STRING` | 总异常缺口数量 |
| `gap_detail_json` | `STRING` | 缺口明细JSON |
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
