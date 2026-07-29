<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_material_gross_profit_rate3_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 销售日 |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名 |
| `dish_type_children_code` | `STRING` | 菜品分类code |
| `dish_type_children_name` | `STRING` | 菜品分类 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品 |
| `material_code` | `STRING` | 物料 |
| `fact_profit_rate` | `STRING` | 实际毛利率 |
| `theroy_profit_rate` | `STRING` | 理论毛利率 |
| `single_sale_price` | `STRING` | 实际售价 |
| `single_sale_price_consumption` | `STRING` | 实际售价(税后) |
| `fact_cost_price` | `STRING` | 实际成本 |
| `theroy_cost_price` | `STRING` | 理论成本 |
| `total_reduce_sale_num_today` | `STRING` | 实际出库 |
| `material_cost_price` | `STRING` | mbew成本单价 |
| `sale_price` | `STRING` | 单天销售 |
| `sale_quantity` | `STRING` | 单天销量 |
| `actual_gross_profit_caiwu` | `STRING` | 理论毛利率(财务) |
| `theore_gross_profit_caiwu` | `STRING` | 理论毛利率(财务) |
| `price` | `STRING` | 售价 |
| `dish_price` | `STRING` | 单价(税后) |
| `pay_quantity_conv` | `STRING` | 销量（折后） |
| `after_tax_income` | `STRING` | 税后总收入 |
| `theore_cost` | `STRING` | 理论成本 |
| `actual_cost` | `STRING` | 实际成本 |
| `cost_price` | `STRING` | 成本单价 |
| `theore_consumption_weight` | `STRING` | 理论耗用份量 |
| `actual_consumption_weight` | `STRING` | 实际耗用份量 |
| `product_weight` | `STRING` | 出品份量 |
| `material_loss_rate` | `STRING` | 菜品损耗率 |
| `material_foaming_rate` | `STRING` | 菜品泡发率 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
