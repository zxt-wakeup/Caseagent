# udi.src_pos_pro_bom_material_pro_bom_stock_consume_df

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_relate_order_status_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_jxc_bom_base_data_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `bom_relate_id` | `STRING` | bom关系id |
| `material_name` | `STRING` | 物料集名称 |
| `taste_relate_id` | `STRING` | 关联口味 |
| `bom_material_type` | `BIGINT` | 物料集类型 |
| `deduct_id` | `BIGINT` |  |
| `relate_id` | `STRING` |  |
| `bom_relate_id_b` | `STRING` | bom关系id_b |
| `materia_relate_id` | `STRING` | 物料集关系id |
| `material_code` | `STRING` | 物料号 |
| `material_name_b` | `STRING` | 物料名称 |
| `standard_name` | `STRING` | 规格名称 |
| `standard_relate_id` | `STRING` | 规格编码 |
| `stock_usage` | `STRING` | 库存单位用量 |
| `stock_unit` | `STRING` | 库存单位名称 |
| `stock_unit_code` | `STRING` | 库存单位code |
| `dish_unicode` | `STRING` | [A]菜品唯一编码(用于天子星对接) |
| `priority` | `BIGINT` | 优先级（值越大，优先级越高） |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
