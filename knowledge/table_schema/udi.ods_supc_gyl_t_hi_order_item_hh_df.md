# udi.ods_supc_gyl_t_hi_order_item_hh_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_intel_ratio_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/ads_argo_store_quota_df.sql`
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi.sql`
- `knowledge/code/ads_gyl_real_order_num_item_hi_wg.sql`
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`
- `knowledge/code/dwd_gyl_real_order_id_hi.sql`
- `knowledge/code/dwd_gyl_real_order_owid_hi.sql`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_order_store_material_price_df.sql`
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
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `main_order_code` | `STRING` | 主订单号 |
| `main_line_no` | `STRING` | 主订单行号 |
| `order_code` | `STRING` | 订单号 |
| `line_no` | `BIGINT` | 行号 |
| `item_status` | `STRING` | 订单行明细状态 |
| `product_code` | `STRING` | 商品编码 |
| `product_name` | `STRING` | 商品名称 |
| `product_name_simple` | `STRING` | 商品名称拼音简称 |
| `gaia_product_code` | `STRING` | GAIA 系统商品CODE |
| `sap_product_code` | `STRING` | SAP 商品编码 |
| `order_num` | `DECIMAL(38,18)` | 订单数量 |
| `real_ship_num` | `DECIMAL(38,18)` | 实发数量 |
| `receipt_num` | `DECIMAL(38,18)` | 签收数量 |
| `is_free` | `BIGINT` | 是否免费(0-否，1-是) |
| `price` | `DECIMAL(38,18)` | 单价 |
| `franchise_price` | `DECIMAL(38,18)` | 加盟价 |
| `arrival_period` | `BIGINT` | 交货日期 |
| `unit_no` | `STRING` | 单位code |
| `unit_name` | `STRING` | 单位名称 |
| `standard` | `STRING` | 规格 |
| `total_amount` | `DECIMAL(38,18)` | 总价 |
| `lot_no` | `STRING` | 批次号 |
| `remark` | `STRING` | 备注 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` |  |
| `last_modifier` | `STRING` | 更新人 |
| `last_modifier_time` | `DATETIME` | 更新时间 |
| `supplier_code` | `STRING` | 供应商code |
| `supplier_name` | `STRING` | 供应商名称 |
| `delivery_type` | `STRING` | 业务类型 KC ZF ZS 直发 直送  库存 |
| `cancel_reason` | `STRING` | 取消原因 数据字典 |
| `cancel_remark` | `STRING` | 取消说明 |
| `cancel_person` | `STRING` | 取消人 |
| `product_type` | `BIGINT` | 商品类型 1:自营 2：待仓 |
| `tax` | `STRING` | 销项税 |
| `tax_rate` | `STRING` | 价格税率 |
| `supplier_type` | `STRING` | 供应商类型 |
| `sign_person` | `STRING` | 签收人 |
| `mapping_goods_name` | `STRING` | 映射物料名称 |
| `base_unit_order_num` | `DECIMAL(38,18)` | 基本单位订货量 |
| `base_unit_code` | `STRING` | 基本单位 |
| `base_unit_name` | `STRING` | 基本单位名称 |
| `mapping_goods_py_full` | `STRING` | 映射物料拼音全称 |
| `mapping_goods_py_short` | `STRING` | 映射物料拼音简称 |
| `storage_code` | `STRING` | 分库编码 |
| `storage_name` | `STRING` | 分库名称 |
| `check_unit_code` | `STRING` | 盘点单位编码 |
| `check_unit_name` | `STRING` | 盘点单位名称 |
| `check_unit_num` | `DECIMAL(38,18)` | 盘点数量 |
| `mapping_goods_code` | `STRING` | 映射物料编码 |
| `is_history` | `BIGINT` | 是否为历史 0_是 1_不是 |
| `storage_prop` | `STRING` | 分库属性 0：智慧菜品    1：常规开货    2：员工餐    3：大宗零库存    4：其他    5：开货报错处理 |
| `archived` | `BIGINT` | 0表示删除，1表示正常 |
| `fixed_assets_flag` | `STRING` | 是否固定资产: 0 否; 1 是; 2按价格 |
| `fixed_assets_code` | `STRING` | 固定资产编号 |
| `asset_code` | `STRING` | 固定资产编码 |
| `wbs` | `STRING` | wbs元素 |
| `subject_category` | `STRING` | 科目分配类别 |
| `cost_center` | `STRING` | 成本中心 |
| `cooperate_business_id` | `STRING` | 合作业务编码 |
| `cooperate_business_name` | `STRING` | 合作业务名称 |
| `lower_tolerance` | `STRING` | 允差值下浮动 |
| `floating_tolerance` | `STRING` | 允差值上浮动 |
| `order_changed` | `BIGINT` | 订单修改标红 1是 0否 |
| `can_delete` | `BIGINT` | 是否可删除,1是,0否 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `correlation_order_code` | `STRING` | 相关单号 |
| `temp_id` | `BIGINT` | 购物车编码用于排序 |
| `gift_quantity` | `DECIMAL(38,18)` | 赠送数量 |
| `third_order_code` | `STRING` | 第三方单号 |
| `third_receipt_num` | `DECIMAL(38,18)` | 第三方签收数量 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `tax_code` | `STRING` | 税码 |
| `push_system` | `STRING` | 推送平台编码:gaia(交付)，zgpt(直购平台) |
| `total_category` | `STRING` | 总账科目编码 |
| `is_price_tax` | `BIGINT` | 是否价内税  1 是    0 否 |
| `advance_payment_type` | `STRING` | 预付款类型（M 强制预付定金；N 没有预付定金） |
| `advance_payment_rate` | `STRING` | 预付款比列（使用时需要转换成百分比） |
| `advance_payment_date` | `DATETIME` | 预付款日期 |
| `advance_payment_amount` | `DECIMAL(38,18)` | 预付款金额 |
| `execution_id` | `STRING` | 执行单号 |
| `execution_line_no` | `BIGINT` | 执行单行号 |
| `purchase_org` | `STRING` | 采购组织 |
| `sap_purchase_group_code` | `STRING` | sap采购组编码 |
| `supplier_sap_code` | `STRING` | 供应商sap编码 |
| `currency` | `STRING` | 币种 |
| `tax_price` | `STRING` | 是否含税价（P1- 含税价，P2- 不含税） |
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
