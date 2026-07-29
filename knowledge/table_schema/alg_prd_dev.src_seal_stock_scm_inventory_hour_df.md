<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_seal_stock_scm_inventory_hour_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/智能投放分析1211.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_id` | `STRING` | POS门店ID |
| `province_name` | `STRING` | 省 |
| `province_code` | `STRING` | 省code |
| `city_name` | `STRING` | 市 |
| `city_code` | `STRING` | 市code |
| `depots_name` | `STRING` | 分库名称 |
| `depots_code` | `STRING` | 分库code |
| `material_code` | `STRING` | 物料名称code |
| `material_name` | `STRING` | 物料名称 |
| `material_unit_code` | `STRING` | 物料单位code |
| `material_unit` | `STRING` | 物料单位 |
| `goods_name` | `STRING` | 货物类型 |
| `goods_code` | `STRING` | 货物类型code |
| `open_time` | `DATETIME` | 最新的开货时间 |
| `total_inventory` | `DOUBLE` | 总库存 |
| `surplus_available_stock` | `DOUBLE` | 剩余库存 |
| `available_stock` | `DOUBLE` | 剩余可用库存 |
| `loss_inventory` | `DOUBLE` | 报损库存 |
| `differences_inventory` | `DOUBLE` | 差异库存 |
| `refund_lock_inventory` | `DOUBLE` | 退货预占库存 |
| `seal_order_lock_inventory` | `DOUBLE` | 销售订单预占库存 |
| `refund_inventory` | `DOUBLE` | 退货库存 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `mapping_goods_py_full` | `STRING` | 映射物料名称全拼 |
| `mapping_goods_py_short` | `STRING` | 映射物料名称简拼 |
| `version` | `BIGINT` | 版本号（乐观锁） |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
