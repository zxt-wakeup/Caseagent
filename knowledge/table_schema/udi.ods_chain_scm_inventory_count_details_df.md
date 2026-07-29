# udi.ods_chain_scm_inventory_count_details_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `task_code` | `STRING` | 盘点任务code |
| `province_name` | `STRING` | 省份 |
| `province_code` | `STRING` | 省份code |
| `city_name` | `STRING` | 城市名字 |
| `city_code` | `STRING` | 城市code |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_id` | `STRING` | POS门店ID |
| `depots_name` | `STRING` | 分库名称 |
| `depots_code` | `STRING` | 分库code |
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `material_unit_code` | `STRING` | 物料单位code |
| `material_unit` | `STRING` | 物料单位 |
| `goods_name` | `STRING` | 货物类型 |
| `goods_code` | `STRING` | 货物类型code |
| `sorting_inventory` | `DOUBLE` | 盘点库存 |
| `surplus_available_stock` | `DOUBLE` | 剩余库存 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `change_amount` | `STRING` | 盘盈盘亏；变化量 |
| `inventory_date` | `STRING` | 盘点时间 |
| `inventory_user_code` | `STRING` | 盘点人code |
| `inventory_user_name` | `STRING` | 盘点人名字 |
| `dr` | `STRING` | Y删除；N存在 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `mapping_goods_py_full` | `STRING` | 映射物料全拼 |
| `mapping_goods_py_short` | `STRING` | 映射物料简拼 |
| `general_ledger_code` | `STRING` | 总账科目code |
| `general_ledger_name` | `STRING` | 总账科目名称 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `DATETIME` | 增量数据批量写入时间 |
| `seal_order_lock_inventory` | `DOUBLE` | 盘点前的预占库存 |
| `available_stock` | `DOUBLE` | 盘点前剩余可用库存 |
| `refund_lock_inventory` | `DOUBLE` | 盘点前的退货预占库存 |
| `count_type` | `STRING` | 盘点类型 1 库存盘点 2 pos物料盘点 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
