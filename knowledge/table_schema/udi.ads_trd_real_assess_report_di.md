# udi.ads_trd_real_assess_report_di

## 来源任务
- `knowledge/code/ads_argo_store_transfer_time_ratio_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务时间 |
| `shop_id` | `STRING` | 门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `real_tabs_num` | `BIGINT` | 所有餐位数 |
| `bill_amt_actual` | `DECIMAL(38,18)` | 实时销售收入 |
| `bill_origin_money` | `DECIMAL(38,18)` | 账单原始金额 |
| `busi_table_nums` | `BIGINT` | 实时结账桌数 |
| `bill_mbr_num` | `BIGINT` | 实时到店会员数 |
| `busi_table_nums_qt` | `BIGINT` | 实时开台桌数 |
| `busi_table_nums_q1` | `BIGINT` | 实时第1周期桌数 |
| `busi_table_nums_q2` | `BIGINT` | 实时第2周期桌数 |
| `busi_table_nums_q3` | `BIGINT` | 实时第3周期桌数 |
| `busi_table_nums_q4` | `BIGINT` | 实时第4周期桌数 |
| `bill_amt_coupon` | `DECIMAL(38,18)` | 实时现金红包金额 |
| `bill_amt_discount` | `DECIMAL(38,18)` | 实时打折金额 |
| `bill_amt_free_charge` | `DECIMAL(38,18)` | 实时免单金额 |
| `bill_amt_gift_card` | `DECIMAL(38,18)` | 实时赠卡抵消金额 |
| `bill_amt_ignore` | `DECIMAL(38,18)` | 实时抹零金额 |
| `bill_amt_points` | `DECIMAL(38,18)` | 实时积分抵现金额 |
| `bill_cnts` | `BIGINT` | 实时账单笔数 |
| `dining_person_nums` | `BIGINT` | 实时就餐人数 |
| `dish_receivable_money` | `DECIMAL(38,18)` | 菜品应收金额 |
| `dish_discount_money` | `DECIMAL(38,18)` | 菜品折扣金额 |
| `dish_avg_bill_discount_money` | `DECIMAL(38,18)` | 菜品分摊折扣金额 |
| `dish_ignore_money` | `DECIMAL(38,18)` | 菜品自动抹零分摊金额 |
| `dish_gift_card_money` | `DECIMAL(38,18)` | 菜品赠卡金额 |
| `goods_money` | `DECIMAL(38,18)` | 销售商品收入 |
| `busi_table_nums_before` | `DECIMAL(38,18)` | 实时结账桌数(考核折合前) |
| `table_num_assess` | `DECIMAL(38,18)` | 营业桌数(考核) |
| `table_turn_rate_assess` | `DECIMAL(38,18)` | 翻台率(考核) |
| `bill_event_time_max` | `DATETIME` | 账单表-最新事件时间 |
| `order_event_time_max` | `DATETIME` | 菜品订单表-最新事件时间 |
| `coupon_event_time_max` | `DATETIME` | 礼券消费流水表-最新事件时间 |
| `discount_event_time_max` | `DATETIME` | 折扣记录表-最新事件时间 |
| `pt` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `pt` | `STRING` |  |
