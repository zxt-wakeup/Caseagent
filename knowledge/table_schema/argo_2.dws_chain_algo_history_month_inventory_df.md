# argo_2.dws_chain_algo_history_month_inventory_df

## 来源任务
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名称 |
| `delivery_date` | `STRING` | 交货日期 |
| `sale_date` | `STRING` | 销售日期 |
| `sale_end_date` | `STRING` | 开货量销售截止日 |
| `delivery_time` | `STRING` | 备货天数 |
| `material_code` | `STRING` | 物料编码 |
| `onthewaynum` | `STRING` | 物料数量(基本单位) |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `forecast_qty` | `STRING` | 预测桌数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
