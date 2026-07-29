# argo_2.src_jxc_gyl_t_customer_product_supply_rel_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/src_jxc_gyl_t_customer_product_supply_rel_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键id |
| `customer_id` | `STRING` | 客户编号 |
| `customer_type` | `STRING` | 客户类型 1集团 2公司 3门店  4档口 |
| `product_id` | `STRING` | 商品编号 |
| `supply_subject_id` | `STRING` | 供货主体编号 |
| `supply_subject_type` | `STRING` | 供货主体类型 1蜀海\|客户库存 2供应商 3工厂 7代仓供应商 |
| `delivery_type` | `STRING` | ZF 直发 ZS直送 |
| `is_default` | `BIGINT` | 是否默认 1是 0否 |
| `customer_category` | `STRING` | 客户类别：WXKH外销客户，NXKH内销客户，CWKH财务客户，YCXKH一次性客户，SQKH社区客户 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `DATETIME` | 最后修改时间 |
| `cooperate_business_id` | `STRING` | 合作业务编码 |
| `supply_tenant_code` | `BIGINT` | 供货方租户编码 |
| `supply_instance_code` | `STRING` | 供货方实例编码 |
| `sale_org_code` | `STRING` | 销售组织编码 |
| `tenant_code` | `STRING` | 租户编号 |
| `instance_code` | `STRING` | 实例编号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
