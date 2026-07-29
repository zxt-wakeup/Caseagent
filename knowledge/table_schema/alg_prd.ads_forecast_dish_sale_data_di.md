# alg_prd.ads_forecast_dish_sale_data_di

## 来源任务
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `stock_unit` | `STRING` | 库存名称 |
| `biz_date` | `STRING` | 销售日 |
| `forecast_qty` | `FLOAT` | 预测量 |
| `forecast_version` | `STRING` | 版本 |
| `source` | `STRING` | 来源 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据时间 |
| `flag` | `INT` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
