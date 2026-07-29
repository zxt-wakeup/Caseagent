# argo_2.dwd_forecast_dish_sale_data_df

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 物料基本单位 |
| `biz_date` | `STRING` | 销售日 |
| `forecast_qty` | `STRING` | 预测量 |
| `forecast_version` | `STRING` | 版本 |
| `source` | `STRING` | 来源 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据时间 |
| `flag` | `INT` |  |
| `ds` | `STRING` | 日期 |
| `type` | `STRING` | 类型 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
| `type` | `STRING` | 类型 |
