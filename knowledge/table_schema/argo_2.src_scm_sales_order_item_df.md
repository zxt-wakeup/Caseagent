# argo_2.src_scm_sales_order_item_df

## 来源任务
- `knowledge/code/dwd_argo_revice_collect_date_df.sql`
- `knowledge/code/src_scm_sales_order_item_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `scm_sales_order_id` | `STRING` | 蜀海销售单id |
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` |  |
| `gaia_product_code` | `STRING` | gaya物料code |
| `business_type` | `STRING` | 直送类型  ZS 直送 FZS 非直送 |
| `recommend_num` | `DECIMAL(38,18)` | 推荐要货数量 |
| `actual_num` | `DECIMAL(38,18)` | 实际要货数量 |
| `recommend_unit` | `STRING` | 推荐要货单位 |
| `actual_unit` | `STRING` | 实际要货单位 |
| `recommend_unit_code` | `STRING` | 推荐要货单位code |
| `actual_unit_code` | `STRING` | 实际要货单位code |
| `expect_time` | `STRING` | 预计交货时间 |
| `parent_category_id` | `STRING` | 一级分类id |
| `parent_category_name` | `STRING` | 一级分类名称 |
| `category_id` | `STRING` | 二级分类id |
| `category_name` | `STRING` | 二级分类名称 |
| `creator` | `STRING` | 创建人姓名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `modifier` | `STRING` | 修改人姓名 |
| `modify_time` | `TIMESTAMP` | 修改时间 |
| `ts` | `BIGINT` | 时间戳 |
| `dr` | `STRING` | 删除标记 |
| `shu_hai_order_code` | `STRING` | 蜀海订单明细对应的单号,防止一对多关系 存放在item |
| `shu_hai_order_item_status` | `STRING` | 蜀海订单明细对应的订单状态 |
| `actual_supplier` | `STRING` | 实际开货供应商 |
| `actual_supplier_code` | `STRING` | 实际开货供应商Code |
| `shu_hai_purchase_price` | `DECIMAL(38,18)` | 蜀海订单回调采购价格 |
| `material_sort` | `BIGINT` | 物料下单顺序 |
| `fail_reason` | `STRING` | 蜀海返回的开货失败原因 |
| `status` | `BIGINT` | 0：未开货，1：成功，2：失败 |
| `snapshot_json` | `STRING` | 物料明细快照信息 |
| `creator_code` | `STRING` | 创建人Code |
| `modifier_code` | `STRING` | 修改人Code |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
