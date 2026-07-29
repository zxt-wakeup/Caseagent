# argo_2.ads_scm_collect_discard_product_rel_di

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `corp_code` | `STRING` | 租户编码 |
| `customer_code` | `STRING` | 客户编码 |
| `source_code` | `STRING` | gaia系统的商品编码 |
| `sku_code` | `STRING` | sku编码 |
| `spu_code` | `STRING` | 商品spu编码 |
| `storage_type` | `STRING` | 分库类型 |
| `storage_code` | `BIGINT` | 分库编码 |
| `storage_name` | `STRING` | 分库名称 |
| `is_default` | `STRING` | 是否通用(1:通用0:个性化) |
| `min_quantity` | `DECIMAL(11,2)` | 最小起订量 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `TIMESTAMP` | 最后修改时间 |
| `status` | `INT` | 状态:1有效0无效 |
| `category_third_id` | `STRING` | 商品三级分类id |
| `sku_name` | `STRING` | sku名称 |
| `sku_type` | `INT` | 商品类型1:自营2带仓 |
| `sap_code` | `STRING` | sap编码ipms对应上的物料编码 |
| `unit_name` | `STRING` | 单位名称(基本单位) |
| `unit_code` | `STRING` | 单位编码(基本单位) |
| `sku_specs` | `STRING` | 商品规格 |
| `sku_name_py_full` | `STRING` | sku名称拼音全拼 |
| `sku_name_py_short` | `STRING` | sku名称拼音简拼 |
| `business_type` | `STRING` | 业务类型：ZS/FZS |
| `category_name` | `STRING` | 类目名称 |
| `sap_shop_code` | `STRING` | sap编码 |
| `shop_code` | `STRING` | 标准编码 |
| `shop_id` | `STRING` | pos门店id |
| `shop_name` | `STRING` | pos门店名称 |
| `city_code` | `STRING` | 城市code |
| `city_name` | `STRING` | 城市名字 |
| `province_name` | `STRING` | 省份名字 |
| `province_code` | `STRING` | 省份code |
| `category_two_id` | `STRING` | 商品二级分类id |
| `category_two_name` | `STRING` | 商品二级分类名称 |
| `category_one_id` | `STRING` | 商品一级分类id |
| `category_one_name` | `STRING` | 商品一级分类名称 |
| `dr` | `STRING` |  |
| `etl_time` | `BIGINT` | 版本号 |
| `own_category_id` | `STRING` | 自建分类id |
| `own_category_name` | `STRING` | 自建分类名称 |
| `own_category_parent_id` | `STRING` | 父级分类id |
| `own_category_parent_name` | `STRING` | 父级分类名称 |
| `material_group_id` | `STRING` | 物料集id |
| `category_id_2` | `STRING` | 二级分类编码 |
| `category_name_2` | `STRING` | 二级分类名称 |
| `ds` | `STRING` |  |
| `config_value` | `STRING` | 分类（领用collect、废弃discard） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `config_value` | `STRING` | 分类（领用collect、废弃discard） |
