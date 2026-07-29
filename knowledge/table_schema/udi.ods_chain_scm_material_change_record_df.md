# udi.ods_chain_scm_material_change_record_df

## 来源任务
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/ads_argo_return_ratio_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_avg_dailysales_df.sql`
- `knowledge/code/dwd_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_material_grading_wi_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_jxc_takeout_order_alarm_di.sql`
- `knowledge/code/dwd_sap_inventory_deal_mi.py`
- `knowledge/code/dws_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_08_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | id |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `shop_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_unit` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `change_amount` | `DOUBLE` | 变更数量 |
| `old_amount` | `DOUBLE` | 变更前数量 |
| `new_amount` | `DOUBLE` | 变更后数量 |
| `change_type` | `STRING` | 变更类型 |
| `change_type_name` | `STRING` | 变更类型名称 |
| `change_time` | `DATETIME` | 变更时间 |
| `extend_item_id` | `STRING` | 扩展-其他单据id |
| `platform` | `STRING` | 单据平台 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 更新时间 |
| `etl_flag` | `STRING` |  |
| `etl_date` | `STRING` |  |
| `etl_time` | `DATETIME` |  |
| `dish_info` | `STRING` | 菜品规格及信息：展示菜品的名称及规格名称，以“—”连接，换行括号内展示菜品编码以及规格编码。仅门店销售出库时填充此字段 |
| `dish_num` | `DOUBLE` | 数量 |
| `surplus_available_stock` | `DOUBLE` | 剩余库存 |
| `refund_lock_inventory` | `DOUBLE` | 退货预占库存 |
| `seal_order_lock_inventory` | `DOUBLE` | 销售订单预占库存 |
| `dish_id` | `STRING` | 中台使用；pro_dish_list_detail表中的dish_id |
| `dish_bom_detail_id` | `STRING` | bom物料详情的主键id |
| `busi_date` | `STRING` | 业务日期 |
| `bill_no` | `STRING` | 账单编号 |
| `ds` | `STRING` |  |

## 数据保留说明

- 该表仅保存近 7 天数据；排查历史日期 case 时，如果按历史分区未查到记录，不能直接判定业务上没有流水，需要结合归档表、下游沉淀表或其他历史留存口径继续核验。

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
