# udi.ods_shuhai_t_hi_order_item_df

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `main_order_code` | `STRING` | 主订单号 |
| `main_line_no` | `STRING` | 主订单行号 |
| `order_code` | `STRING` | 订单号 |
| `line_no` | `INT` | 行号 |
| `item_status` | `STRING` | 订单行明细状态 |
| `product_code` | `STRING` | 商品编码 |
| `product_name` | `STRING` | 商品名称 |
| `product_name_simple` | `STRING` | 商品名称拼音简称 |
| `gaia_product_code` | `STRING` | GAIA 系统商品CODE |
| `sap_product_code` | `STRING` | SAP 商品编码 |
| `order_num` | `DECIMAL(12,2)` | 订单数量 |
| `real_ship_num` | `DECIMAL(12,2)` | 实发数量 |
| `receipt_num` | `DECIMAL(12,2)` | 签收数量 |
| `is_free` | `INT` | 是否免费(0-否，1-是) |
| `price` | `DECIMAL(12,4)` | 单价 |
| `franchise_price` | `DECIMAL(12,4)` | 加盟价 |
| `arrival_period` | `INT` | 交货日期 |
| `unit_no` | `STRING` | 单位code |
| `unit_name` | `STRING` | 单位名称 |
| `standard` | `STRING` | 规格 |
| `total_amount` | `DECIMAL(13,4)` | 总价 |
| `lot_no` | `STRING` | 批次号 |
| `remark` | `STRING` | 备注 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `TIMESTAMP` |  |
| `last_modifier` | `STRING` | 更新人 |
| `last_modifier_time` | `TIMESTAMP` | 更新时间 |
| `supplier_code` | `STRING` | 供应商code |
| `supplier_name` | `STRING` | 供应商名称 |
| `delivery_type` | `STRING` | 业务类型 KC ZF ZS 直发 直送  库存 |
| `cancel_reason` | `STRING` | 取消原因 数据字典 |
| `cancel_remark` | `STRING` | 取消说明 |
| `cancel_person` | `STRING` | 取消人 |
| `product_type` | `INT` | 商品类型 1:自营 2：待仓 |
| `tax` | `STRING` | 销项税 |
| `tax_rate` | `STRING` | 价格税率 |
| `supplier_type` | `STRING` | 供应商类型 |
| `sign_person` | `STRING` | 签收人 |
| `mapping_goods_name` | `STRING` | 映射物料名称 |
| `base_unit_order_num` | `DECIMAL(12,2)` | 基本单位订货量 |
| `base_unit_code` | `STRING` | 基本单位 |
| `base_unit_name` | `STRING` | 基本单位名称 |
| `mapping_goods_py_full` | `STRING` | 映射物料拼音全称 |
| `mapping_goods_py_short` | `STRING` | 映射物料拼音简称 |
| `storage_code` | `STRING` | 分库编码 |
| `storage_name` | `STRING` | 分库名称 |
| `check_unit_code` | `STRING` | 盘点单位编码 |
| `check_unit_name` | `STRING` | 盘点单位名称 |
| `check_unit_num` | `DECIMAL(12,2)` | 盘点数量 |
| `mapping_goods_code` | `STRING` | 映射物料编码 |
| `is_history` | `INT` | 是否为历史 0_是 1_不是 |
| `storage_prop` | `STRING` | 分库属性 0：智慧菜品    1：常规开货    2：员工餐    3：大宗零库存    4：其他    5：开货报错处理 |
| `archived` | `INT` | 0表示删除，1表示正常 |
| `fixed_assets_flag` | `STRING` | 是否固定资产: 0 否; 1 是; 2按价格 |
| `fixed_assets_code` | `STRING` | 固定资产编号 |
| `asset_code` | `STRING` | 固定资产编码 |
| `wbs` | `STRING` | wbs元素 |
| `subject_category` | `STRING` | 科目分配类别 |
| `cost_center` | `STRING` | 成本中心 |
| `cooperate_business_id` | `STRING` | 合作业务编码 |
| `cooperate_business_name` | `STRING` | 合作业务名称 |
| `lower_tolerance` | `STRING` | 允差值下浮动 |
| `floating_tolerance` | `STRING` | 允差值上浮动 |
| `order_changed` | `INT` | 订单修改标红 1是 0否 |
| `can_delete` | `INT` | 是否可删除,1是,0否 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `correlation_order_code` | `STRING` | 相关单号 |
| `temp_id` | `BIGINT` | 购物车编码用于排序 |
| `gift_quantity` | `DECIMAL(12,2)` | 赠送数量 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
