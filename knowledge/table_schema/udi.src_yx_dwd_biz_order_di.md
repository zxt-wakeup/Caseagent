# udi.src_yx_dwd_biz_order_di

## 来源任务
- `knowledge/code/dwd_jxc_takeout_order_alarm_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `order_id` | `BIGINT` | 订单标识（主键） |
| `organization_id` | `BIGINT` | 组织标识（外键） |
| `instance_id` | `BIGINT` | 实例标识（外键） |
| `tenant_id` | `BIGINT` | 租户标识（外键） |
| `seller_id` | `BIGINT` | 商户标识（外键） |
| `shop_id` | `BIGINT` | 门店标识（外键） |
| `member_id` | `BIGINT` | 会员标识（外键） |
| `shop_code` | `STRING` | 门店编码 |
| `order_code` | `STRING` | 订单编码 |
| `ext_order_code` | `STRING` | 订单扩展编码 |
| `order_channel` | `STRING` | 订单渠道 |
| `total_amount` | `DECIMAL(38,18)` | 交易总额 |
| `pay_amount` | `DECIMAL(38,18)` | 实付金额 |
| `freight_amount` | `DECIMAL(38,18)` | 运费金额 |
| `discount_amount` | `DECIMAL(38,18)` | 优惠金额 |
| `coupon_amount` | `DECIMAL(38,18)` | 券核销金额 |
| `use_points` | `BIGINT` | 使用积分（0：否；1：是） |
| `points_amount` | `DECIMAL(38,18)` | 积分抵扣金额 |
| `account_amount` | `DECIMAL(38,18)` | 储值抵扣金额 |
| `other_discount_amount` | `DECIMAL(38,18)` | 其他优惠金额 |
| `shop_discount_amount` | `DECIMAL(38,18)` | 门店优惠金额 |
| `item_count` | `BIGINT` | 商品数量 |
| `pay_type` | `STRING` | 支付类型 |
| `pick_type` | `STRING` | 取餐类型 |
| `dinner_count` | `BIGINT` | 用餐人数 |
| `latitude` | `STRING` | 送餐经度 |
| `longitude` | `STRING` | 送餐纬度 |
| `has_invoice` | `BIGINT` | 开具发票（0：否；1：是） |
| `invoice_type` | `BIGINT` | 发票类型 |
| `invoice_title` | `STRING` | 发票抬头 |
| `invoice_taxpayer` | `STRING` | 纳税人识别号 |
| `description` | `STRING` | 描述 |
| `place_time` | `DATETIME` | 下单时间 |
| `delivery_time` | `DATETIME` | 交单时间 |
| `order_type` | `STRING` | 订单类型 |
| `ext_fields` | `STRING` | 扩展字段 |
| `status` | `STRING` | 订单状态 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 更新时间 |
| `member_type` | `STRING` | 会员类型 |
| `recipient_name` | `STRING` | 收件人姓名 |
| `recipient_province` | `STRING` | 收件人省份 |
| `recipient_city` | `STRING` | 收件人城市 |
| `recipient_area` | `STRING` | 收件人区 |
| `recipient_address` | `STRING` | 收件人地址 |
| `recipient_phone` | `STRING` | 收件人手机号 |
| `channel_service_fee` | `DECIMAL(38,18)` | 渠道服务费 |
| `usermobile` | `STRING` | 下单人手机号 |
| `total_discount_freight` | `DECIMAL(38,18)` | 配送费优惠金额 |
| `delivery_type` | `BIGINT` | 配送类型 0：自配送 1：第三方配送 |
| `discount_cn` | `STRING` |  |
| `transaction_id` | `STRING` | 支付单号 |
| `box_amount` | `DECIMAL(38,18)` | 餐盒费 |
| `pack_fee_amount` | `DECIMAL(38,18)` | 打包费 |
| `remark` | `STRING` | 备注 |
| `commision_amount` | `DECIMAL(38,18)` | 平台佣金 |
| `trade_no` | `STRING` | 编号 |
| `partner_order_id` | `STRING` | 父id |
| `user_channel` | `STRING` | 渠道 |
| `dt` | `BIGINT` | 分区日期 |
| `data_source` | `STRING` | 数据区分字段 |
| `third_party_shop_name` | `STRING` | 美团、饿了么门店名称 |
| `is_book` | `BIGINT` | 是否预约单：1：即时，2：预约 |
| `third_party_shop_id` | `STRING` | 美团、饿了么平台ID |
| `end_time` | `DATETIME` | 三方平台完成时间 |
| `order_minutes_time` | `DECIMAL(38,18)` | 三方平台完单时长（分钟） |
| `send_time` | `DATETIME` | 预计送达时间 |
| `new_status` | `STRING` | 订单状态 |
| `delivery_code` | `STRING` | 配送单号 |
| `merchant_price` | `DECIMAL(38,18)` | 商家实收金额 |
| `tip_amount` | `DECIMAL(38,18)` | 骑手小费 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
