<!-- generated-from-code-ddl -->
# `uat.ads_dish_unicode_new_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/dwd_dish_new_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `area_city_id` | `STRING` | 城市 |
| `pro_id` | `STRING` | 省份 |
| `store_name` | `STRING` | 门店名称 |
| `dish_type_children_code` | `STRING` | 分类编码 |
| `dish_type_children_name` | `STRING` | 分类名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_name` | `STRING` | 规格信息 |
| `dish_price` | `STRING` | 新品价格 |
| `sx_effect_time` | `STRING` | 上新时间 |
| `dish_dd` | `STRING` | 菜品售卖天数 |
| `sale_quantity` | `STRING` | 昨日销量 |
| `neighbor_dish_code` | `STRING` | 对标菜品编码 |
| `neighbor_dish_name` | `STRING` | 对标菜品名称 |
| `re_standard_name` | `STRING` | 对标菜品规格 |
| `re_dish_price` | `STRING` | 对标品价格 |
| `re_sale_quantity` | `STRING` | 对标品历史销量 |
| `cosine_score` | `STRING` | 对标品相似度 |
| `qty_b` | `STRING` | 运营干预对标品编码 |
| `qty_b_d` | `STRING` | 运营干预对标品菜品名称 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
