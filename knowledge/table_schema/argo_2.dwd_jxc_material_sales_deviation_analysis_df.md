# argo_2.dwd_jxc_material_sales_deviation_analysis_df

## 来源任务
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_material_sales_deviation_analysis_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `date_attribute` | `STRING` | 日期属性（高峰/低峰） |
| `material_unit` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `today_sales_quantity` | `STRING` | 今日本时段前销售额 |
| `history_avg_sales_quantity` | `STRING` | 历史高低峰平均销售量 |
| `history_avg_sales_quantity_after` | `STRING` | 历史同期本时段后销售额 |
| `today_sales_ratio` | `STRING` | 销售比例（今日/历史） |
| `today_sales_growth_rate` | `STRING` | 销售增长率（(今日-历史)/历史） |
| `forecast_sales_after_hour_quantity` | `STRING` | 预测本时段后销售额 |
| `forecast_today_sales_quantity` | `STRING` | 预测今日销售额 |
| `surplus_available_stock` | `STRING` | 剩余可用库存 |
| `sales_gap` | `STRING` | 销售缺口 |
| `etl_time` | `DATETIME` | ETL处理时间 |
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
