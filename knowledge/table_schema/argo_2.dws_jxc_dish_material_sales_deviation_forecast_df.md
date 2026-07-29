# argo_2.dws_jxc_dish_material_sales_deviation_forecast_df

## 来源任务
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 基本单位 |
| `today_sales_quantity` | `STRING` | 今日销量 |
| `history_avg_sales_quantity` | `STRING` | 历史同期平均销售数量 |
| `history_avg_sales_quantity_after` | `STRING` | 本时段后历史同期平均销售数量 |
| `today_sales_deviation_rate` | `STRING` | 销售偏差率（今日/历史平均） |
| `today_sales_growth_rate` | `STRING` | 销售增长率（(今日-历史)/历史） |
| `today_sales_change` | `STRING` | 销售变化量（今日-历史） |
| `forecast_today_sales_quantity` | `STRING` | 今日预测销量 |
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
