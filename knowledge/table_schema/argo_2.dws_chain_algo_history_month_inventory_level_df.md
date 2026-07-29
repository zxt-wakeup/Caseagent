# argo_2.dws_chain_algo_history_month_inventory_level_df

## 来源任务
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店code |
| `material_code` | `STRING` | 物料编码 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `store_name` | `STRING` | 门店名称 |
| `delivery_time` | `STRING` | 备货天数分组 |
| `onthewaynum_1` | `STRING` | 备货数量_低水位 |
| `onthewaynum_2` | `STRING` | 备货数量_中低水位 |
| `onthewaynum_3` | `STRING` | 备货数量_中水位 |
| `onthewaynum_4` | `STRING` | 备货数量_中高水位 |
| `onthewaynum_5` | `STRING` | 备货数量_高水位 |
| `forecast_qty_1` | `STRING` | 预测桌数_低水位 |
| `forecast_qty_2` | `STRING` | 预测桌数_中低水位 |
| `forecast_qty_3` | `STRING` | 预测桌数_中水位 |
| `forecast_qty_4` | `STRING` | 预测桌数_中高水位 |
| `forecast_qty_5` | `STRING` | 预测桌数_高水位 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
