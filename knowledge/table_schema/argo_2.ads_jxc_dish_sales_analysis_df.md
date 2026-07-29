# argo_2.ads_jxc_dish_sales_analysis_df

## 来源任务
- `knowledge/code/ads_jxc_dish_sales_analysis_df.sql`
- `knowledge/code/ads_jxc_secondary_replenishment_df.sql`
- `knowledge/code/ads_jxc_secondary_replenishment_notice.py`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `version` | `STRING` | 版本号 |
| `pos_store_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `main_dish_flag` | `STRING` | 主菜标识 |
| `abnormal_flag` | `STRING` | 异常标识 |
| `abnormal_reason` | `STRING` | 异常原因 |
| `today_sales_deviation_rate` | `STRING` | 销售偏差率 |
| `today_sales_quantity` | `STRING` | 今日实时销量 |
| `forecast_today_sales_quantity` | `STRING` | 今日预测销量 |
| `today_avg_table_sales` | `STRING` | 今日桌均销量 |
| `history_avg_table_sales` | `STRING` | 历史桌均销量 |
| `history_dish_sales_analysis_data` | `STRING` | 销量分析数据 |
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmdd格式） |
