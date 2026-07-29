# udi.ods_supc_gyl_t_hi_order_hh_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_intel_ratio_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi_wg.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_gyl_real_order_id_hi.sql`
- `knowledge/code/dwd_gyl_real_order_owid_hi.sql`
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `main_order_code` | `STRING` | 主订单号 |
| `order_code` | `STRING` | 订单号 |
| `order_status` | `STRING` | 订单状态，字典表 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `customer_name` | `STRING` | 客户名称 |
| `order_owner` | `STRING` | 下单主体 |
| `order_owner_short_name` | `STRING` | 下单主体简称 |
| `delivery_date` | `DATETIME` | 交货日期 |
| `order_storage_type` | `STRING` | 所属分库类型 |
| `product_category_num` | `BIGINT` | 商品种类 |
| `product_num` | `DECIMAL(38,18)` | 商品数量 |
| `delivery_detail_date` | `STRING` | 到货时间（小时时间段） |
| `creator_id` | `STRING` | 创建人ID |
| `creator` | `STRING` | 创建人 |
| `create_name` | `STRING` | 创建用户名 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_level` | `STRING` | 创建订单人level |
| `last_modifier` | `STRING` | 更新人 |
| `last_modifier_time` | `DATETIME` |  |
| `remark` | `STRING` | 备注 |
| `cancel_reason` | `STRING` | 取消原因 数据字典 |
| `cancel_remark` | `STRING` | 取消说明 |
| `receiver_owner` | `STRING` | 收货方 |
| `receiver_linkman` | `STRING` | 收货联系人 |
| `receiver_mobile` | `STRING` | 收货联系手机 |
| `receiver_province` | `STRING` | 收货省 |
| `receiver_city` | `STRING` | 收货市 |
| `receiver_area` | `STRING` | 收货区 |
| `receiver_address` | `STRING` | 收货详细地址 |
| `transfer_name` | `STRING` | 移动类型名称 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `region_code` | `STRING` | 区域code |
| `region_name` | `STRING` | 区域名称 |
| `despatch_mode` | `BIGINT` | 1 自提 0 送货上门 |
| `urgent_flag` | `BIGINT` | 加急：0加急 1非加急 |
| `ref_code` | `STRING` | 关联单号 |
| `order_type` | `STRING` | 订单类型  SALE 销售订单 SUPPLEMENT 补签订单 |
| `receiver_time` | `DATETIME` | 收货日期 |
| `can_receipt` | `BIGINT` | 是否可以签收 1 是 0 否 列表页展示使用 |
| `can_cancel` | `BIGINT` | 是否可以取消 1是 0 否  列表页展示使用 |
| `order_source` | `STRING` |  |
| `urgent_owner` | `STRING` | 加急费用承担组织 |
| `split_group` | `STRING` | 拆分 组 ZS FACTORY OTHER |
| `storage_prop` | `STRING` | 分库属性    0：智慧菜品    1：常规开货    2：员工餐    3：大宗零库存    4：其他    5：开货报错处理 |
| `archived` | `BIGINT` | 0表示删除，1表示正常 |
| `can_edit` | `BIGINT` | 是否可以编辑 1是 0否 列表页展示使用 |
| `is_need_notice` | `BIGINT` | 是否发布试运营通知: 0 否; 1 是 |
| `receiver_province_code` | `STRING` | 收货省份编码 |
| `receiver_city_code` | `STRING` | 收货城市编码 |
| `receiver_area_code` | `STRING` | 收货区编码 |
| `can_return` | `BIGINT` | 是否可以编辑 1是 0否 列表页展示使用 |
| `receive_id` | `STRING` | 收货方编码 |
| `order_changed` | `BIGINT` | 订单修改标红 1是 0否 |
| `correlation_order_code` | `STRING` | 大宗相关单号 |
| `third_order_code` | `STRING` | 第三方单号 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `country` | `STRING` | 国家编码 |
| `country_name` | `STRING` | 国家名称 |
| `phone_area` | `STRING` | 电话区号 |
| `invoice_no` | `STRING` | 发票号 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
