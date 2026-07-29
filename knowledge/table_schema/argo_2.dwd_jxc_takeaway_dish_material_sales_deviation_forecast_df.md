# argo_2.dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df

## 来源任务
- `knowledge/code/dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `adb_date` | `STRING` | 业务日期 |
| `date_attribute` | `STRING` | 日期属性 |
| `today_sales_quantity` | `DOUBLE` | 今日销售数量 |
| `history_avg_sales_quantity` | `DOUBLE` | 历史同期平均销售数量 |
| `history_avg_sales_quantity_after` | `DOUBLE` | 本时段后历史同期平均销售数量 |
| `today_sales_deviation_rate` | `DOUBLE` | 销售偏差率（今日/历史平均） |
| `today_sales_growth_rate` | `DOUBLE` | 销售增长率（(今日-历史)/历史） |
| `today_sales_change` | `DOUBLE` | 销售变化量（今日-历史） |
| `forecast_today_sales_quantity` | `DOUBLE` | 今日预测销售数量 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
