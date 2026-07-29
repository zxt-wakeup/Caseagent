# uds.ads_trd_krywm_store_bill_sum_di

## 来源任务
- `knowledge/code/ads_algo_kry_120days_bill_df.sql`
- `knowledge/code/ads_trd_krywm_store_bill_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `adb_time` | `STRING` | 数据日期 |
| `data_time` | `STRING` | 数据时间 |
| `kry_store_id` | `STRING` | 客如云门店ID |
| `kry_store_name` | `STRING` | 客如云门店名称 |
| `source_name` | `STRING` | 订单来源 |
| `trade_num` | `STRING` | 订单数 |
| `busi_date` | `STRING` | 营业日期 |
| `time_region` | `STRING` | 归属时段 |
| `time_region_name` | `STRING` | 归属时段名称 |
| `pay_mode` | `STRING` | 支付方式 |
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
| `kry_amount_tax` | `STRING` | 客如云收入金额含税 |
| `kry_amount` | `STRING` | 客如云收入金额不含税 |
| `etl_time` | `STRING` | 数据更新时间 |
| `order_channel` | `STRING` | 订单渠道 |
| `ds` | `STRING` | 日分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日分区 |
