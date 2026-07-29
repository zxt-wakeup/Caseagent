# argo_2.dwd_jxc_bom_base_data_df

## 来源任务
- `knowledge/code/dwd_jxc_bom_base_data_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `standard_name` | `STRING` | 规格名称 |
| `stock_usage` | `STRING` | 库存单位用量 |
| `stock_unit_code` | `STRING` | 库存单位code |
| `stock_unit_name` | `STRING` | 库存单位名称 |
| `dish_unicode` | `STRING` | 菜品唯一短编码 |
| `standard_relate_id` | `STRING` | 规格编码 |
| `loss_rate` | `STRING` | 损耗率 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
