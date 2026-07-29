# edw_prd.dwd_trd_pos_bill_di

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/ads_delivery_split_result_di.sql`
- `knowledge/code/dwd_alg_table_hour_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_dish_hour_forecast_monitor_df.sql`
- `knowledge/code/dwd_forecast_dish_package_new_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_id` | `STRING` | 主键 |
| `store_code` | `STRING` | 店铺ID |
| `store_name` | `STRING` | 店铺名称 |
| `open_time` | `DATETIME` | 开台时间 |
| `bill_time` | `DATETIME` | 结账时间 |
| `clear_time` | `DATETIME` | 清台时间 |
| `busi_date` | `DATETIME` | 营业日期 |
| `create_time` | `DATETIME` | 创建时间 |
| `modify_time` | `DATETIME` | 修改时间 |
| `ts` | `DATETIME` | 时间戳 |
| `bill_no` | `STRING` | 账单编号 |
| `mbr_id` | `STRING` | 会员ID |
| `store_nickname` | `STRING` | 门店别名 |
| `bill_status` | `STRING` | 整单状态(多种状态的组合，打折、免单、抹零、奉送、退菜等，中间逗号隔开) |
| `pay_status` | `STRING` | 账单支付状态 |
| `combine_status` | `STRING` | 并台状态,0:未合并,1:子桌台,2:父桌台 |
| `daily_status` | `STRING` | 日结状态0,未日结1，日结中，2已经日结 |
| `sales_mode` | `BIGINT` | 销售模式（1=堂吃，2=外卖，3=外送） |
| `bill_remark` | `STRING` | 整单备注 |
| `table_no` | `BIGINT` | 桌位名称 |
| `parent_id` | `STRING` | 父桌台 |
| `table_split_no` | `BIGINT` | 子桌台编号 |
| `account_emp_id` | `STRING` | 结账服务员ID |
| `account_emp_name` | `STRING` | 结账服务员姓名 |
| `discount_emp_id` | `STRING` | 优惠服务员ID |
| `discount_emp_name` | `STRING` | 优惠服务员姓名 |
| `stand_emp_id` | `STRING` | 开台服务员ID |
| `stand_emp_name` | `STRING` | 开台服务员, 取准确看台服务员，要从菜品表取数 |
| `time_region` | `STRING` | 开台时间四个时段 |
| `time_slot` | `STRING` | 分24小时 |
| `is_area_room` | `BIGINT` | 是否包间(1是 0否) |
| `is_empl_dining` | `BIGINT` | 是否员工餐(1是 0否) |
| `is_ustu_discount` | `BIGINT` | 是否大学生优惠支付(1是 0否) |
| `is_free_charge` | `BIGINT` | 是否免单(1是 0否) |
| `is_discount` | `BIGINT` | 是否打折(1是 0否) |
| `is_give` | `BIGINT` | 是否奉送(1是 0否)(暂时不可用) |
| `is_aa` | `BIGINT` | 是否AA(1是 0否) |
| `coupon_discount` | `DOUBLE` | 礼券折扣率 |
| `code_discount` | `DOUBLE` | 编码折扣率 |
| `discount_rate` | `DOUBLE` | 账单折扣率 |
| `bak1` | `DOUBLE` | 备用字段1 |
| `busi_table_cou` | `BIGINT` | 统计桌数 |
| `person_cou` | `BIGINT` | 就餐人数 |
| `small_powder_cou` | `BIGINT` | 小料数量 |
| `bill_money` | `DOUBLE` | 账单金额 |
| `bill_origin_money` | `DOUBLE` | 账单原始金额 |
| `account_money` | `DOUBLE` | 账单应付款 |
| `allowance_money` | `DOUBLE` | 折让金额 |
| `coupon_money` | `DOUBLE` | 现金券金额 |
| `coupon_use_money` | `DOUBLE` | 使用消费券金额 |
| `discount_money` | `DOUBLE` | 折扣金额 |
| `dish_money` | `DOUBLE` | 菜品金额 |
| `free_charge_money` | `DOUBLE` | 免单金额 |
| `gift_card_money` | `DOUBLE` | 赠卡金额 |
| `gift_dish_money` | `DOUBLE` | 赠菜金额 |
| `ignore_money` | `DOUBLE` | 抹零金额 |
| `points_money` | `DOUBLE` | 积分抵现金额 |
| `reduce_money` | `DOUBLE` | 优惠金额 |
| `retreat_dish_money` | `DOUBLE` | 退菜金额 |
| `service_money` | `DOUBLE` | 服务费 |
| `goods_money` | `DOUBLE` | 商品收入 |
| `receivable_money` | `DOUBLE` | 应收 IF(免单金额>0, 账单原始金额 - 免单金额，账单原始金额 - 优惠金额) |
| `actual_bill_money` | `DOUBLE` | 实际收入 实际收入(账单应付款-赠卡金额-积分抵现金-现金券金额) |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `stu_discount_name` | `STRING` | 大学生支付宝优惠卷名称 |
| `stu_discount_money` | `STRING` | 大学生支付宝折扣金额 |
| `stu_coupon_discount` | `STRING` | 大学生支付宝优惠卷折扣率 |
| `opposite_account` | `STRING` | 支付宝账号 |
| `schedule_name` | `STRING` | 班次 |
| `discount_reason` | `STRING` | 折扣原因 |
| `table_money` | `DOUBLE` | 桌台费用 |
| `taxation_money` | `DOUBLE` | 税金 |
| `is_take_out_table` | `STRING` | 港澳台是否外卖台(1:是,0:否) |
| `is_parenting` | `BIGINT` | 是否包含儿童(1是,0否) |
| `pay_miscellaneous` | `DOUBLE` | 杂项代付金额 |
| `is_ustu_vip_discount` | `BIGINT` | 是否包含大学生专享优惠菜品 |
| `student_money` | `DOUBLE` | 大学生专享菜品优惠金额 |
| `promotion_money` | `DOUBLE` | 动促优惠金额 |
| `purchase_money` | `DOUBLE` | 加购价优惠金额 |
| `free_benefit_money` | `DOUBLE` | 黑海权益优惠金额 |
| `main_waiter_id` | `STRING` | 专属客户经理编码 |
| `main_waiter_name` | `STRING` | 专属客户经理姓名 |
| `tax_money` | `STRING` | 税金 |
| `discount_service_money` | `DOUBLE` | 服务费优惠金额(线上) |
| `service_discount_amt` | `DOUBLE` | 服务费优惠金额(线下) |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
