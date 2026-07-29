# udi.src_chain_scm_inventory_count_details_time11_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`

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
| `sorting_inventory` | `DECIMAL(38,18)` | 本次盘点库存 |
| `surplus_available_stock` | `DECIMAL(38,18)` | 盘点前剩余库存 |
| `available_stock` | `DECIMAL(38,18)` | 盘点前剩余可用库存 |
| `last_sorting_inventory` | `DECIMAL(38,18)` | 上一次盘点库存 |
| `last_inventory_date` | `DATETIME` | 上一次盘点时间 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `change_amount` | `DECIMAL(38,18)` | 盘盈盘亏；变化量 |
| `seal_order_lock_inventory` | `DECIMAL(38,18)` | 盘点前的预占库存 |
| `refund_lock_inventory` | `DECIMAL(38,18)` | 盘点前的退货预占库存 |
| `has_inventory` | `STRING` | 是否入库  Y 是 N 否 |
| `inventory_time` | `BIGINT` | 实际入库时间 |
| `inventory_appoint_time` | `BIGINT` | 预计入库时间 |
| `inventory_date` | `DATETIME` | 盘点时间 |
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
| `count_type` | `STRING` | 盘点类型 1 库存盘点 2 pos物料盘点 |
| `is_new` | `STRING` | 是否默认物料 1 默认物料 2 自选物料  |
| `material_unit_total` | `STRING` | 盘点提交的多单位集合 |
| `is_review` | `BIGINT` | 是否复盘 0:未复盘 1:复盘 |
| `check_num` | `DECIMAL(38,18)` | 复核数量 |
| `parent_category_id` | `STRING` | 一级分类id |
| `category_id` | `STRING` | 二级分类id |
| `check_time` | `DATETIME` | 复核时间 |
| `complete_time` | `DATETIME` | 门店提交时间 |
| `dr_time` | `DATETIME` |  |
| `initial_num` | `DECIMAL(38,18)` | 初盘数量 |
| `first_material_unit_total` | `STRING` | 初盘盘点记录 |
| `sync_sap_num` | `DECIMAL(38,18)` | 同步sap数量 |
| `sap_inventory_num` | `DECIMAL(38,18)` | sap库存 |
| `open_time` | `DATETIME` | 开货时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
