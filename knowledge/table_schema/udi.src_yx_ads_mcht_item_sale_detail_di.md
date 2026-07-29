# udi.src_yx_ads_mcht_item_sale_detail_di

## 来源任务
- `knowledge/code/dwd_jxc_takeout_order_alarm_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `stat_date` | `STRING` | 统计日期 |
| `sale_date` | `STRING` | 销售日期 |
| `organization_id` | `BIGINT` | 组织ID |
| `organization_name` | `STRING` | 组织名称 |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `parent_shop_code` | `STRING` | 父店编码 |
| `parent_shop_name` | `STRING` | 父店名称 |
| `item_name` | `STRING` | 商品名称 |
| `item_code` | `STRING` | 商品编码 |
| `sale_type` | `STRING` | 售卖类型 |
| `parent_item_name` | `STRING` | 关联套餐名称 |
| `parent_item_code` | `STRING` | 关联套餐编码 |
| `mkt_channel` | `STRING` | 推广渠道 |
| `sub_mkt_channel` | `STRING` | 细分推广渠道 |
| `product_line` | `STRING` | 业务线 |
| `item_type` | `STRING` | 商品类型 |
| `item_type_name` | `STRING` | 商品类型名称 |
| `sku_id` | `STRING` | 规格id |
| `sku_name` | `STRING` | 规格名称 |
| `sku_code` | `STRING` | 规格编码 |
| `trade_no` | `STRING` | 订单编号 |
| `order_code` | `STRING` | 渠道订单号 |
| `order_channel` | `STRING` | 订单渠道 |
| `order_channel_name` | `STRING` | 订单渠道名称 |
| `total_amount` | `DECIMAL(38,18)` | 商品销售额 |
| `discount_amount` | `DECIMAL(38,18)` | 优惠总额 |
| `actaul_amount` | `DECIMAL(38,18)` | 商品实收 |
| `discount_code` | `STRING` | 优惠项目编码 |
| `tenant_id` | `BIGINT` | 租户ID |
| `shop_type` | `BIGINT` | 店铺类型 |
| `shop_type_name` | `STRING` | 店铺类型名称 |
| `category_name` | `STRING` | 餐品类目 |
| `place_time` | `DATETIME` | 下单时间 |
| `pay_time` | `DATETIME` | 支付完成时间 |
| `send_time` | `DATETIME` | 预约时间 |
| `delivery_time` | `DATETIME` | 骑手取餐时间 |
| `end_time` | `DATETIME` | 订单完成时间 |
| `performance_date` | `DATETIME` | 营业日期 |
| `ipms_item_code` | `STRING` | ipms菜品编码 |
| `ipms_sku_code` | `STRING` | ipms规格编码 |
| `performance_type` | `STRING` | 履约类型 |
| `performance_type_name` | `STRING` | 履约类型名称 |
| `order_status` | `STRING` | 订单状态 |
| `order_status_name` | `STRING` | 订单状态名称 |
| `quantity` | `BIGINT` | 完成销量 |
| `dt` | `BIGINT` | 数据分区标识 |
| `shop_category_code` | `STRING` | 门店经营类型 |
| `business_category_code` | `STRING` | 商品品类 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
