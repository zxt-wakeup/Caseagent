# udi.src_supc_gyl_t_hi_order_hh_df

## 来源任务
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `main_order_code` | `STRING` | 主订单号 |
| `order_code` | `STRING` | 订单号 |
| `order_status` | `STRING` | 订单状态，字典表 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `customer_name` | `STRING` | 客户名称 |
| `order_owner` | `STRING` | 下单主体 |
| `order_owner_short_name` | `STRING` | 下单主体简称 |
| `delivery_date` | `DATETIME` | 交货日期 |
| `order_storage_type` | `STRING` | 所属分库类型 |
| `product_category_num` | `BIGINT` | 商品种类 |
| `product_num` | `DECIMAL(38,18)` | 商品数量 |
| `delivery_detail_date` | `STRING` | 到货时间（小时时间段） |
| `creator_id` | `STRING` | 创建人ID |
| `creator` | `STRING` | 创建人 |
| `create_name` | `STRING` | 创建用户名 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_level` | `STRING` | 创建订单人level |
| `last_modifier` | `STRING` | 更新人 |
| `last_modifier_time` | `DATETIME` |  |
| `remark` | `STRING` | 备注 |
| `cancel_reason` | `STRING` | 取消原因 数据字典 |
| `cancel_remark` | `STRING` | 取消说明 |
| `receiver_owner` | `STRING` | 收货方 |
| `receiver_linkman` | `STRING` | 收货联系人 |
| `receiver_mobile` | `STRING` | 收货联系手机 |
| `receiver_province` | `STRING` | 收货省 |
| `receiver_city` | `STRING` | 收货市 |
| `receiver_area` | `STRING` | 收货区 |
| `receiver_address` | `STRING` | 收货详细地址 |
| `transfer_name` | `STRING` | 移动类型名称 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `region_code` | `STRING` | 区域code |
| `region_name` | `STRING` | 区域名称 |
| `despatch_mode` | `BIGINT` | 1 自提 0 送货上门 |
| `urgent_flag` | `BIGINT` | 加急：0加急 1非加急 |
| `ref_code` | `STRING` | 关联单号 |
| `order_type` | `STRING` | 订单类型  SALE 销售订单 SUPPLEMENT 补签订单 |
| `receiver_time` | `DATETIME` | 收货日期 |
| `can_receipt` | `BIGINT` | 是否可以签收 1 是 0 否 列表页展示使用 |
| `can_cancel` | `BIGINT` | 是否可以取消 1是 0 否  列表页展示使用 |
| `order_source` | `STRING` |  |
| `urgent_owner` | `STRING` | 加急费用承担组织 |
| `split_group` | `STRING` | 拆分 组 ZS FACTORY OTHER |
| `storage_prop` | `STRING` | 分库属性    0：智慧菜品    1：常规开货    2：员工餐    3：大宗零库存    4：其他    5：开货报错处理 |
| `archived` | `BIGINT` | 0表示删除，1表示正常 |
| `can_edit` | `BIGINT` | 是否可以编辑 1是 0否 列表页展示使用 |
| `is_need_notice` | `BIGINT` | 是否发布试运营通知: 0 否; 1 是 |
| `receiver_province_code` | `STRING` | 收货省份编码 |
| `receiver_city_code` | `STRING` | 收货城市编码 |
| `receiver_area_code` | `STRING` | 收货区编码 |
| `can_return` | `BIGINT` | 是否可以编辑 1是 0否 列表页展示使用 |
| `receive_id` | `STRING` | 收货方编码 |
| `order_changed` | `BIGINT` | 订单修改标红 1是 0否 |
| `correlation_order_code` | `STRING` | 大宗相关单号 |
| `third_order_code` | `STRING` | 第三方单号 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `country` | `STRING` | 国家编码 |
| `country_name` | `STRING` | 国家名称 |
| `phone_area` | `STRING` | 电话区号 |
| `invoice_no` | `STRING` | 发票号 |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
