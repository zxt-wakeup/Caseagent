<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_material_gross_profit_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 销售日 |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名 |
| `pos_store_id` | `STRING` | 门店code |
| `sap_store_id` | `STRING` | 门店code |
| `dish_type_children_code` | `STRING` | 菜品分类code |
| `dish_type_children_name` | `STRING` | 菜品分类 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `sale_quantity` | `STRING` | 销量 |
| `sale_price` | `STRING` | 销售额 |
| `material_code` | `STRING` | 物料 |
| `stock_usage` | `STRING` | 库存单位名称 |
| `stock_usage_total` | `STRING` | 库存单位code |
| `rate` | `STRING` | 物料占比 |
| `material_cost_price` | `STRING` | 物料成本 |
| `total_reduce_sale_num_today` | `STRING` | 出库数量 |
| `material_usage` | `STRING` | 菜品出库名称 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
