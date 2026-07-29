# udi.gyl_t_product_sku_3

## 来源任务
- `knowledge/code/dwd_jxc_store_material_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键id |
| `corp_code` | `STRING` | 租户编码 |
| `customer_code` | `STRING` | 客户编码 |
| `spu_code` | `STRING` | 商品spuID |
| `spu_type` | `STRING` | 商品类型 |
| `sku_code` | `STRING` | 商品skuID |
| `sku_name` | `STRING` | 商品sku名称 |
| `sku_name_py_full` | `STRING` | sku名称拼音全拼 |
| `sku_name_py_short` | `STRING` | sku名称拼音简拼 |
| `sku_type` | `STRING` | 1：自营；2:代仓 |
| `category_third_id` | `STRING` | 三级类目id |
| `unit_name` | `STRING` | 单位名称 |
| `unit_code` | `STRING` | 单位编码 |
| `base_unit_code` | `STRING` | 基本单位编码 |
| `base_unit_name` | `STRING` | 基本单位名称 |
| `sku_extend_properties` | `STRING` | 商品扩展属性 |
| `sku_properties` | `STRING` | 商品属性 |
| `sku_specs` | `STRING` | 商品规格 |
| `conversion_value` | `STRING` | 换算比值 |
| `conversion_numerator` | `BIGINT` | 转化分子 |
| `conversion_denominatr` | `BIGINT` | 转化分母 |
| `source_code` | `STRING` | 源系统编码 |
| `sap_code` | `STRING` | sap编码 |
| `product_owner_type` | `BIGINT` | 所属集团类型【1代仓客户\|2供应商\|3加工厂\|4蜀海公司】 |
| `product_owner_code` | `STRING` | 所属集团编码 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `DATETIME` | 最后修改时间 |
| `fixed_assets_flag` | `STRING` | 是否固定资产,0否,1是 |
| `check_rule1` | `STRING` | 费用核算规则-1级科目 |
| `check_rule2` | `STRING` | 费用核算规则-2级科目 |
| `standard_desc` | `STRING` | 规格描述 |
| `conversion_sku_id` | `STRING` | 基础转化SKU编码 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
