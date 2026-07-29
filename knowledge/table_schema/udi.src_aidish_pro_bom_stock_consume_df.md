# udi.src_aidish_pro_bom_stock_consume_df

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_open_dish_off_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_scm_material_unit_base_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `bom_relate_id` | `STRING` | bom主表关系id |
| `relate_id` | `STRING` | 关系id |
| `materia_relate_id` | `STRING` | 物料集关系id |
| `material_code` | `STRING` | 物料号 |
| `material_name` | `STRING` | 物料名称 |
| `standard_name` | `STRING` | 规格名称 |
| `standard_relate_id` | `STRING` | 规格编码 |
| `stock_usage` | `STRING` | 库存单位用量 |
| `stock_unit` | `STRING` | 库存单位名称 |
| `stock_unit_code` | `STRING` | 库存单位code |
| `updated_name` | `STRING` | 更新人 |
| `updated_time` | `DATETIME` | 更新时间 |
| `updated_code` | `STRING` | 更新人编码 |
| `dr` | `STRING` | 是否删除 |
| `change_status` | `STRING` | 暂时弃用此字段 |
| `dish_unicode` | `STRING` | [A]菜品唯一编码(用于天子星对接) |
| `status` | `STRING` | Y不使用该规格  N使用该规格 |
| `channel_code` | `STRING` | 业务渠道 |
| `priority` | `BIGINT` | 优先级（值越大，优先级越高） |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
