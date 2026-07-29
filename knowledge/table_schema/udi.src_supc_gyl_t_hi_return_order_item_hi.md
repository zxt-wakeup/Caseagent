# udi.src_supc_gyl_t_hi_return_order_item_hi

## 来源任务
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_store_data_base_df.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `product_code` | `STRING` | 商品编码 |
| `product_name` | `STRING` | 商品名称 |
| `return_status` | `STRING` | 明细退货状态，字典表 |
| `apply_code` | `STRING` | 申请退货单号 |
| `order_item_id` | `BIGINT` | 订单明细行ID |
| `order_code` | `STRING` | 订单号 |
| `order_num` | `DECIMAL(38,18)` | 订单数量 |
| `apply_return_num` | `DECIMAL(38,18)` | 申请退货数量 |
| `return_num` | `DECIMAL(38,18)` | 实退数量 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `remark` | `STRING` | 备注 |
| `lot_no` | `STRING` | 批次号 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `last_modifier` | `STRING` |  |
| `last_modifier_time` | `TIMESTAMP` |  |
| `audit_opinion` | `STRING` | 审核意见 |
| `supplier_code` | `STRING` | 供应商code |
| `supplier_name` | `STRING` | 供应商name |
| `delivery_type` | `STRING` | 业务类型 KC ZF ZS 直发 直送  库存 |
| `expand_json` | `STRING` | 扩展字段 |
| `standard` | `STRING` | 规格 |
| `unit_name` | `STRING` |  |
| `sap_product_code` | `STRING` |  |
| `gaia_product_code` | `STRING` |  |
| `creator` | `STRING` |  |
| `conversion_return_num` | `DECIMAL(38,18)` | 转换申请退货数量 |
| `conversion_unit_name` | `STRING` | 退货单位名称 |
| `conversion_unit_code` | `STRING` | 退货单位编码 |
| `conversion_product_code` | `STRING` | 退货商品编码 |
| `unit_code` | `STRING` | 单位编码 |
| `conversion_product_name` | `STRING` | 转换退货名称 |
| `price` | `DECIMAL(38,18)` | 单价 |
| `mapping_goods_name` | `STRING` | 映射物料名称 |
| `base_unit_order_num` | `DECIMAL(38,18)` | 基本单位订货量 |
| `base_unit_code` | `STRING` | 基本单位 |
| `base_unit_name` | `STRING` | 基本单位名称 |
| `mapping_goods_py_full` | `STRING` | 映射物料拼音全称 |
| `mapping_goods_py_short` | `STRING` | 映射物料拼音简称 |
| `storage_code` | `STRING` | 分库编码 |
| `storage_name` | `STRING` | 分库名称 |
| `check_unit_code` | `STRING` | 盘点单位编码 |
| `check_unit_name` | `STRING` | 盘点单位名称 |
| `check_unit_num` | `DECIMAL(38,18)` | 盘点数量 |
| `mapping_goods_code` | `STRING` | 映射物料编码 |
| `line_no` | `BIGINT` | 行号 |
| `is_history` | `BIGINT` | 是否为历史 0_是 1_不是 |
| `archived` | `BIGINT` | 0表示删除，1表示正常 |
| `third_order_code` | `STRING` | 第三方退货单号 |
| `audit_time` | `TIMESTAMP` | 审核时间 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `tax_code` | `STRING` | 税码 |
| `tax_rate` | `STRING` | 价格税率 |
| `execution_id` | `STRING` | 执行单号 |
| `execution_line_no` | `BIGINT` | 执行单行号 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `cooperate_business_id` | `STRING` | 合作业务编码 |
| `cooperate_business_name` | `STRING` | 合作业务名称 |
| `currency` | `STRING` | 币种 |
| `tax_price` | `STRING` | 是否含税价（P1- 含税价，P2- 不含税） |
| `return_reason` | `STRING` | 退货原因 |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
