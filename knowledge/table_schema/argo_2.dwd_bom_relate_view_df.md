# argo_2.dwd_bom_relate_view_df

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_relate_order_status_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_jxc_bom_base_data_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 主数据门店id |
| `bom_relate_id` | `STRING` | BOM集id |
| `dish_code` | `STRING` | 菜品编码 |
| `store_old_code` | `STRING` | 门店老编码 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
