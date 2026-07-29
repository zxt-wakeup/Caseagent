# argo_2.ads_forecast_dish_sale_data_df

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`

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
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
