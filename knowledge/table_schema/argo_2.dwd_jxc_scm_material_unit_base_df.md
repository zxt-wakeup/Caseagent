# argo_2.dwd_jxc_scm_material_unit_base_df

## 来源任务
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_avg_dailysales_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_deal_replace_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_order_store_material_price_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_scm_material_unit_base_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_ultra_short_shelf_life_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`
- `knowledge/code/dwd_stock_opengoods_signfor_hi.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 物料基本单位code |
| `material_base_unit_name` | `STRING` | 物料基本单位名称 |
| `unit_molecule` | `STRING` | 分子 |
| `unit_denominator` | `STRING` | 分母 |
| `proportion` | `DOUBLE` | 物料单位比例 |
| `material_unit_code` | `STRING` | 可开货单位编码 |
| `material_unit_name` | `STRING` | 可开货单位名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
