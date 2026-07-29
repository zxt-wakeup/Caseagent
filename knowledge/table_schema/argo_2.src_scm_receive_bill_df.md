# argo_2.src_scm_receive_bill_df

## 来源任务
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/src_scm_receive_bill_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键id |
| `receive_date` | `TIMESTAMP` | 交货日期 |
| `receive_bill_id` | `STRING` | 收货单号 |
| `receiving_status` | `STRING` | 收货状态 0未签收，1已签收 2 签收中 |
| `supplier_code` | `STRING` | 供应商编号 |
| `supplier_name` | `STRING` | 供应商名称 |
| `receive_type` | `STRING` | 收货类型,是否水果，0不是，1是 |
| `shop_id` | `STRING` | 门店shop_id |
| `shop_name` | `STRING` | 门店名称 |
| `sap_code` | `STRING` | 门店sap编码 |
| `delivery_method` | `STRING` | 送货方式 |
| `weighing_test` | `STRING` | 是否称重检测0：不是，1是 |
| `consignee` | `STRING` | 收货人 |
| `consignee_no` | `STRING` | 收货人code |
| `receiving_time` | `TIMESTAMP` | 收货时间 |
| `is_del` | `STRING` | 是否删除，N存在，Y删除 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `order_type` | `STRING` | 订单类型枚举 常规订单：REGULAR_ORDER 补签:SUPPLEMENT_RETURN 大宗零库存:ZERO_STOCK 片区零库存:AREA_STOCK 直送:ZS |
| `customer_code` | `STRING` | 门店蜀海编码 |
| `remark` | `STRING` | 直送备注信息 |
| `remark_sync_flag` | `STRING` | 直送备注是否同步到蜀海 0未同步 1已同步 |
| `remark_sync_order_code` | `STRING` | 直送备注同步对应的订单号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
