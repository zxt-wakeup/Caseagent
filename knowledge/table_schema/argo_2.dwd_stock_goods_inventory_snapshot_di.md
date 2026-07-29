# argo_2.dwd_stock_goods_inventory_snapshot_di

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_stock_goods_inventory_snapshot_di.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `surplus_available_stock` | `DOUBLE` | 剩余库存 |
| `available_stock` | `DOUBLE` | 剩余可用库存 |
| `source` | `STRING` | 来源 |
| `change_time` | `DATETIME` | 变更时间 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `pos_store_id` | `STRING` | pos门店id |
| `material_name` | `STRING` | 物料名称 |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
