# argo_2.dwd_material_relate_priority_df

## 来源任务
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `pos_store_id` | `STRING` |  |
| `store_code` | `STRING` |  |
| `sap_store_id` | `STRING` |  |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品code |
| `bom_relate_id` | `STRING` | bom主表关系id |
| `bom_material_type` | `STRING` | 1:非口味，2:口味 |
| `materia_relate_id` | `STRING` | 物料集关系id |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `priority` | `STRING` | 物料集扣减优先级 |
| `last_order_time` | `DATETIME` | 最后一次下单时间 |
| `grounding_time` | `DATETIME` | 上架时间 |
| `rn` | `STRING` | 物料订货优先级 |
| `dwd_material_relate_priority_df` | `STRING` | 口味id |
| `sap_code_new` | `STRING` | 蜀海是否可开货 |
| `recommend_flag_new` | `STRING` | 是否配置可智能开货 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
