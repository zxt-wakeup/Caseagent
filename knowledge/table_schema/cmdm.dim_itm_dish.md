# cmdm.dim_itm_dish

## 来源任务
- `knowledge/code/ads_algo_notin_freq_in_yyconf_df.sql`
- `knowledge/code/ads_argo_guqing_ratio_df.sql`
- `knowledge/code/ads_argo_prepare_dish_hour_df.sql`
- `knowledge/code/ads_argo_store_dish_can_sales_num_df.sql`
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_dish_open_time_ex_df.sql`
- `knowledge/code/ads_gq_rate_monitor_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_dish_base_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_relate_order_status_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_dish_hour_forecast_df.sql`
- `knowledge/code/dwd_dish_hour_forecast_monitor_df.sql`
- `knowledge/code/dwd_dish_hour_proportion_df.sql`
- `knowledge/code/dwd_dish_level_ABC_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dwd_forecast_dish_basedata_df.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_forecast_dish_package_new_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`
- `knowledge/code/dwd_temp_dev2pro_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_08_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mdm_dish_id` | `STRING` | 维表主键_规格id_菜品id_门店id |
| `pos_store_id` | `STRING` | 门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_id` | `STRING` | 菜品ID |
| `dish_code` | `STRING` | 菜品统一编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_id` | `STRING` | 规格ID |
| `standard_code` | `STRING` | 规格编码 |
| `standard_name` | `STRING` | 规格名称 |
| `unit_name` | `STRING` | 单位名称 |
| `dish_show_name` | `STRING` | 对外展示菜品名称 |
| `dish_type` | `STRING` | 菜品类型1-菜2-锅底4-套餐 |
| `dish_type_parent_code` | `STRING` | 菜品大类编码 |
| `dish_type_parent_name` | `STRING` | 菜品大类名称 |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `dish_type_children_name` | `STRING` | 菜品小类名称 |
| `dish_short_code` | `STRING` | 菜品短编码 |
| `quick_code` | `STRING` | 助记码 |
| `dish_unicode` | `STRING` | 唯一编码 |
| `introduction` | `STRING` | 产品简介 |
| `dish_price` | `DECIMAL(38,18)` | 菜品单价 |
| `member_price` | `DECIMAL(38,18)` | 会员价 |
| `consumption_rate` | `STRING` | 消费税率 |
| `ts` | `STRING` | 时间戳 |
| `is_sale` | `STRING` | 是否在售 |
| `is_delete` | `STRING` | 是否下架 |
| `print_type` | `STRING` |  |
| `relate_id` | `STRING` | 关联ID |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
