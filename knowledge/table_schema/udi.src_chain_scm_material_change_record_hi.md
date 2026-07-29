# udi.src_chain_scm_material_change_record_hi

## 来源任务
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_argo_realtime_inventory_hf.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_material_sales_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_negative_inventory_di.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df.sql`
- `knowledge/code/dwd_jxc_takeout_material_dish_history_cumulative_record_hf.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_stock_goods_inventory_snapshot_di.sql`
- `knowledge/code/dwd_stock_opengoods_signfor_hi.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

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
| `busi_date` | `STRING` |  |
| `bill_no` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
