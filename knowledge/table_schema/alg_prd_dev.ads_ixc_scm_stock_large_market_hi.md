<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_ixc_scm_stock_large_market_hi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0713盘点大盘MARD数据推送.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `shop_id` | `STRING` | shopId |
| `sap_shop_code` | `STRING` | sap门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `province_code` | `STRING` | 省份code |
| `province_name` | `STRING` | 省份名称 |
| `city_code` | `STRING` | 城市code |
| `city_name` | `STRING` | 城市名称 |
| `own_category_id` | `STRING` | 自定义二级分类id |
| `own_category_name` | `STRING` | 自定义二级分类名称 |
| `own_category_parent_id` | `STRING` | 自定义一级分类id |
| `own_category_parent_name` | `STRING` | 自定义一级分类名称 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
