# argo_2.ads_alg_ieos_marketing_calendar_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/ads_argo_prepare_dish_hour_df.sql`
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_delivery_split_result_di.sql`
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`
- `knowledge/code/ads_frozen_reference_order_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/ads_wm_store_qty_min_max_df.sql`
- `knowledge/code/ads_yq_store_table_min_max_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_material_sales_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`
- `knowledge/code/dwd_jxc_table_sales_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `use_date` | `DATE` | 使用日期 |
| `week_day` | `STRING` | 星期 |
| `festival_holiday` | `STRING` | 节假日 |
| `date_attribute` | `INT` | 日期属性,1:高峰,2:低峰 |
| `rest_day_status` | `INT` | 休息日,1:上班日,2:调休日 |
| `sales_blacklist` | `INT` | 销售黑名单1:是,0:否 |
| `festival_holiday_brand1` | `DECIMAL(38,18)` | 主品牌节假日系数(算法推送) |
| `festival_holiday_brand2` | `DECIMAL(38,18)` | 主品牌节假日系数(算法推送) |
| `create_name` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_name` | `STRING` | 更新人 |
| `update_time` | `DATETIME` | 更新时间 |
| `push_status` | `INT` | 推送状态 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
