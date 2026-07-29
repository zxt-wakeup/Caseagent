# argo_2.dwd_jxc_takeout_order_alarm_di

## 来源任务
- `knowledge/code/ads_jxc_takeout_order_alarm.py`
- `knowledge/code/dwd_jxc_takeout_order_alarm_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 对内门店编码 |
| `store_name` | `STRING` | 对内门店名称 |
| `yx_shop_code` | `STRING` | 对外门店编码 |
| `yx_shop_name` | `STRING` | 对外门店名称 |
| `trade_no` | `STRING` | 云徙订单号 |
| `platform` | `STRING` | 平台 |
| `product_line` | `STRING` | 业务线 |
| `tenant_id` | `STRING` | 租户ID |
| `order_code` | `STRING` | 渠道订单号 |
| `package_name` | `STRING` | 套餐名称 |
| `sub_item_name` | `STRING` | 子商品名称 |
| `expect_dish_unicode` | `STRING` | 子商品编码 |
| `place_time` | `DATETIME` | 订单时间 |
| `first_deduct_time` | `DATETIME` | 扣减时间 |
| `expect_deduct_qty` | `DOUBLE` | 应扣减数量 |
| `actual_deduct_qty` | `DOUBLE` | 实际扣减数量 |
| `order_total_cnt` | `DOUBLE` | 订单总数 |
| `exception_type` | `STRING` | 异常类型 |
| `alarm_time` | `DATETIME` | 报警时间 |
| `brand` | `STRING` | 品牌 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
