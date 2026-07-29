# uds.ads_trd_krywm_bill_info_di

## 来源任务
- `knowledge/code/ads_trd_krywm_store_bill_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `adb_time` | `STRING` | 数据日期 |
| `data_time` | `STRING` | 数据时间 |
| `trade_id` | `STRING` | 订单主键ID |
| `kry_store_id` | `STRING` | 客如云门店ID |
| `kry_store_name` | `STRING` | 客如云门店名称 |
| `trade_type` | `STRING` | 订单类型 |
| `source_name` | `STRING` | 订单来源 |
| `trade_status` | `STRING` | 订单状态（已完成(全部支付)、已退货） |
| `trade_pay_status` | `STRING` | 订单支付状态（已支付、已退款） |
| `create_time` | `STRING` | 下单时间 |
| `pay_time` | `STRING` | 支付时间 |
| `busi_date` | `STRING` | 营业日期 |
| `time_region` | `STRING` | 归属时段 |
| `pay_mode` | `STRING` | 支付方式 |
| `trade_no` | `STRING` | 订单号 |
| `deliver_type` | `STRING` | 就餐类型 |
| `deliver_free` | `STRING` | 配送费 |
| `shop_actual_amount` | `STRING` | 商户实收 |
| `cust_actual_pay` | `STRING` | 顾客实付 |
| `origin_amount` | `STRING` | 账单原始金额 |
| `privileges_total` | `STRING` | 优惠金额（结算表直取） |
| `privileges_amount` | `STRING` | 优惠金额（优惠表求和） |
| `shop_privilege_amount` | `STRING` | 商户优惠金额 |
| `service_privilege_amount` | `STRING` | 平台优惠金额 |
| `service_charge` | `STRING` | 服务费 |
| `etl_time` | `STRING` | 数据更新时间 |
| `time_region_name` | `STRING` | 归属时段名称 |
| `order_channel` | `STRING` | 订单渠道 |
| `ds` | `STRING` | 日分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日分区 |
