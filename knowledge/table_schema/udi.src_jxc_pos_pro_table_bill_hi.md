# udi.src_jxc_pos_pro_table_bill_hi

## 来源任务
- `knowledge/code/dwd_jxc_table_sales_deviation_analysis_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | id |
| `company_id` | `STRING` | 商户ID |
| `shop_id` | `STRING` | 门店ID |
| `table_id` | `STRING` | 桌位ID |
| `table_no` | `BIGINT` | 桌位名称 |
| `order_id` | `STRING` |  |
| `schedule_name_id` | `STRING` | 班次ID |
| `waiter_id` | `STRING` | 看台服务员 |
| `close_bill_waiter_id` | `STRING` | 结账服务员 |
| `discount_waiter_id` | `STRING` | 优惠服务员 |
| `person_num` | `BIGINT` | 消费客数 |
| `bill_origin_money` | `DECIMAL(38,18)` | 账单原始金额 |
| `bill_money` | `DECIMAL(38,18)` | 账单金额 |
| `dish_money` | `DECIMAL(38,18)` | 菜品金额 |
| `account_money` | `DECIMAL(38,18)` | 账单应付款 |
| `service_charge` | `DECIMAL(38,18)` | 服务费 |
| `discount_money` | `DECIMAL(38,18)` | 折扣金额 |
| `allowance_money` | `DECIMAL(38,18)` | 折让金额 |
| `ignore_money` | `DECIMAL(38,18)` | 抹零金额 |
| `free_charge_money` | `DECIMAL(38,18)` | 免单金额 |
| `gift_dish_money` | `DECIMAL(38,18)` | 赠菜金额 |
| `retreat_dish_money` | `DECIMAL(38,18)` | 退菜金额 |
| `coupon_money` | `DECIMAL(38,18)` | 现金券金额 |
| `points_money` | `DECIMAL(38,18)` | 积分抵现金额 |
| `reduce_money` | `DECIMAL(38,18)` | 优惠金额 |
| `member_id` | `STRING` | 消费会员ID |
| `sales_mode` | `BIGINT` | 销售模式（1=堂吃，2=外卖，3=外送） |
| `create_time` | `BIGINT` | 创建时间 |
| `bill_remark` | `STRING` |  |
| `is_print` | `STRING` |  |
| `print_num` | `DECIMAL(38,18)` |  |
| `points_add` | `DECIMAL(38,18)` |  |
| `points_use` | `DECIMAL(38,18)` |  |
| `coupon_add` | `DECIMAL(38,18)` |  |
| `coupon_use` | `DECIMAL(38,18)` | 使用消费券金额 |
| `coupon_discount` | `DECIMAL(38,18)` | 礼券折扣 |
| `combine_table_status` | `STRING` | 并台状态,0:未合并,1:子桌台,2:父桌台 |
| `parent_id` | `STRING` | 父桌台 |
| `modify_time` | `BIGINT` | 修改时间 |
| `bill_no` | `STRING` |  |
| `schedule_name` | `STRING` | 班次名称 |
| `old_num` | `BIGINT` |  |
| `child_num` | `BIGINT` |  |
| `busi_table_num` | `BIGINT` | 统计桌数 |
| `bill_status` | `STRING` | 整单状态（多种状态的组合，打折、免单、抹零、奉送、退菜等，中间逗号隔开） |
| `reserve_bill_no` | `STRING` | 预定单号 |
| `pre_order_no` | `STRING` | 预点单号 |
| `queue_num` | `STRING` | 排位号 |
| `open_time` | `BIGINT` | 开台时间 |
| `order_time` | `BIGINT` | 下单时间 |
| `offer_time` | `BIGINT` | 上一次上菜时间 |
| `confirm_bill_time` | `BIGINT` | 打印审核但时间 |
| `pay_status` | `STRING` | 账单支付状态 |
| `bill_time` | `BIGINT` | 结账时间 |
| `clear_time` | `BIGINT` | 清台时间 |
| `busi_date` | `TIMESTAMP` | 营业日期 |
| `table_message` | `STRING` | 客户留言 |
| `table_split_no` | `BIGINT` | 子桌台编号 |
| `is_sync` | `BIGINT` | 是否已同步 |
| `dr` | `STRING` |  |
| `ts` | `BIGINT` |  |
| `is_daily_summary` | `STRING` | 日结状态0,未日结1，日结中，2已经日结 |
| `gift_card_money` | `DECIMAL(38,18)` |  |
| `open_table_source` | `STRING` |  |
| `server_id` | `STRING` |  |
| `table_bill_alias` | `STRING` |  |
| `is_aa` | `STRING` |  |
| `aa_type` | `STRING` |  |
| `is_confirm` | `STRING` |  |
| `lang_type` | `STRING` |  |
| `language_id` | `STRING` |  |
| `table_money` | `DECIMAL(38,18)` |  |
| `taxation_money` | `DECIMAL(38,18)` |  |
| `is_receipt` | `STRING` |  |
| `bar_counter_no` | `STRING` |  |
| `duty_free` | `STRING` | 免税字段 1免税 0或其他非免税 |
| `duty_free_remark` | `STRING` | 免税备注 |
| `drinks_taxation` | `DECIMAL(38,18)` | 饮料类税金 |
| `resale_taxation` | `DECIMAL(38,18)` | 零售类税金 |
| `instant_taxation` | `DECIMAL(38,18)` | 即食类税金 |
| `temp_1` | `STRING` |  |
| `temp_2` | `STRING` |  |
| `temp_3` | `STRING` |  |
| `temp_4` | `STRING` |  |
| `temp_5` | `STRING` |  |
| `temp_6` | `STRING` |  |
| `contains_children` | `BIGINT` | 是否包含儿童 0 否，1 是 |
| `student_money` | `DECIMAL(38,18)` | 大学生菜品优惠金额 |
| `customer_num` | `BIGINT` | 就餐人数实记录顾客就餐数 |
| `customer_group` | `STRING` | 客群分类code |
| `dining_scene` | `STRING` | 就餐场景code |
| `main_waiter_id` | `STRING` | 专属客户经理编码 |
| `main_waiter_name` | `STRING` | 专属客户经理姓名 |
| `tax_money` | `DECIMAL(38,18)` | 税金 |
| `order_version` | `STRING` | expenseId版本 |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
