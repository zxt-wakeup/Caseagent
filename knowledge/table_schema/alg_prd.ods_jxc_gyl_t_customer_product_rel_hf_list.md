# alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list

## 来源任务
- `knowledge/code/ads_shop_material_list_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `corp_code` | `STRING` | 租户编号 |
| `customer_code` | `STRING` | 客户编码 |
| `source_code` | `STRING` | gaia系统的商品编码 |
| `sku_code` | `STRING` | sku编码 |
| `spu_code` | `STRING` | 商品spu编码 |
| `storage_type` | `STRING` | 分库类型 |
| `storage_code` | `BIGINT` | 分库编码 |
| `is_default` | `STRING` | 是否通用(1:通用,0:个性化) |
| `min_quantity` | `DECIMAL(11,2)` | 最小起订量 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `TIMESTAMP` | 最后修改时间 |
| `status` | `INT` | 状态:1有效,0无效 |
| `category_third_id` | `STRING` | 商品三级分类id |
| `sku_name` | `STRING` | sku名称 |
| `sku_type` | `TINYINT` | 商品类型1:自营,2带仓 |
| `sap_code` | `STRING` | sap编码 |
| `unit_name` | `STRING` | 单位名称 |
| `unit_code` | `STRING` | 单位编码 |
| `sku_specs` | `STRING` | 商品规格 |
| `sku_name_py_full` | `STRING` | sku名称拼音全拼 |
| `sku_name_py_short` | `STRING` | sku名称拼音简拼 |
| `business_type` | `STRING` | 业务类型：ZS/FZS |
| `tag` | `INT` | 标签，0默认，1员工餐无效，2员工餐有效 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `etl_time` | `DATETIME` |  |
| `limit_quantity_day` | `STRING` | 每天限购数量 |
| `limit_quantity_end_date` | `STRING` | 限购失效日期 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
