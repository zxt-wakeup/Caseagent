# udi.ods_chain_scm_inventory_df

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`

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
| `total_inventory` | `DECIMAL(12,2)` | 总库存 |
| `surplus_available_stock` | `DECIMAL(12,2)` | 剩余可用库存 |
| `loss_inventory` | `DECIMAL(12,2)` | 报损库存 |
| `differences_inventory` | `DECIMAL(12,2)` | 差异库存 |
| `refund_lock_inventory` | `DECIMAL(12,2)` | 退货预占库存 |
| `refund_inventory` | `DECIMAL(12,2)` | 退货库存 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `mapping_goods_py_full` | `STRING` | 映射物料名称全拼 |
| `mapping_goods_py_short` | `STRING` | 映射物料名称简拼 |
| `version` | `BIGINT` | 版本号（乐观锁） |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `DATETIME` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
