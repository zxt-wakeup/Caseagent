# argo_2.dwd_jxc_store_material_base_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_imfor_df.sql`
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_algo_strategy_final_date_df.sql`
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_authenticity_inventory_details_df.sql`
- `knowledge/code/ads_argo_collect_discard_details_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/ads_frozen_reference_order_df.sql`
- `knowledge/code/ads_open_dish_off_df.sql`
- `knowledge/code/ads_openstore_store_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_cutoff_material_deal_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`
- `knowledge/code/dwd_jxc_ultra_short_shelf_life_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_feishu_remake_hf.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_sealstock_remake_hf.sql`
- `knowledge/code/dws_algo_day_diff_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `category_id` | `STRING` | 类别id |
| `category_name` | `STRING` | 类别名称 |
| `parent_category_id` | `STRING` | 父类别id |
| `parent_category_name` | `STRING` | 父类别名称 |
| `stock_days` | `BIGINT` | 库存天数 |
| `work_time` | `DOUBLE` |  |
| `city_code` | `STRING` | 城市名称 |
| `city_name` | `STRING` | 城市名称 |
| `sap_store_id` | `STRING` | sap门店编码 |
| `sale_status` | `DOUBLE` | 营业状态编码 |
| `logistic_code` | `STRING` | 物流code |
| `logistic_name` | `STRING` | 物流名称 |
| `spec` | `STRING` | 客户商品关系 |
| `safe_day` | `STRING` | 安全库存天数 |
| `order_date_source` | `STRING` | 开货日期来源 1：门店，2：运营-门店，3：运营-分类，4：运营-物料 |
| `order_date` | `STRING` | 门店物料开货日期 |
| `customer_code` | `STRING` | 蜀海门店编码 |
| `nation_code` | `STRING` | 地区编码 |
| `nation_name` | `STRING` | 地区名称 |
| `prov_code` | `STRING` | 省份编码 |
| `prov_name` | `STRING` | 省份名称 |
| `sale_status_name` | `STRING` | 营业状态名称 |
| `manager_region_name` | `STRING` | 大区经理名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
