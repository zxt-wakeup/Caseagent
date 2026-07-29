<!-- generated-from-code-ddl -->
# `alg_prd.ads_algo_material_inventory_turnover_analysis_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/大宽表建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名称 |
| `store_type` | `STRING` | 门店类型 |
| `parent_category_name` | `STRING` | 父类名 |
| `category_name` | `STRING` | 分类名 |
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `material_unit` | `STRING` | 物料单位 |
| `fc_list` | `STRING` | 预测值 |
| `recommendnum` | `STRING` | 推荐值 |
| `real_ship_num` | `STRING` | 实际下单值 |
| `real_ship_num_with_spec` | `STRING` | 实际下单值(基本单位) |
| `sale_quantity` | `STRING` | 销量 |
| `total_reduce_sale_num_today` | `STRING` | 总出库（转单位后） |
| `reduce_sale_num_today` | `STRING` | 销售出库（转单位后） |
| `scm_collect_num_today` | `STRING` | 领用出库（转单位后） |
| `surplus_available_stock` | `STRING` | 当日8点库存水平 |
| `change_amount` | `STRING` | 盘差 |
| `sorting_inventory` | `STRING` | 盘点时库存 |
| `is_weekend` | `STRING` | 是否工作日 |
| `receive_time` | `STRING` | 收货日期 |
| `order_date` | `STRING` | 订货日 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
