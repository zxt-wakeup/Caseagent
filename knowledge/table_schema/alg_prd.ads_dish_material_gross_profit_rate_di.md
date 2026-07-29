<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_material_gross_profit_rate_di`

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
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `material_code` | `STRING` | 物料 |
| `single_sale_price` | `STRING` | 实际售价 |
| `single_sale_price_consumption` | `STRING` | 实际售价(税后) |
| `fact_cost_price` | `STRING` | 实际成本 |
| `theroy_cost_price` | `STRING` | 理论成本 |
| `fact_profit_rate` | `STRING` | 实际毛利率 |
| `theroy_profit_rate` | `STRING` | 理论毛利率 |
| `theore_gross_profit_caiwu` | `STRING` | 理论毛利率(财务) |
| `actual_gross_profit_caiwu` | `STRING` | 理论毛利率(财务) |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
