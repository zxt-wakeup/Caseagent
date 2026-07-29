# edw_prd.dwt_trd_dish_sale_task_shop_di

## 来源任务
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | [A]点菜日期 |
| `store_code` | `STRING` | [A]门店ID |
| `store_name` | `STRING` | [A]门店名称 |
| `city_code` | `STRING` | [A城市ID |
| `city_name` | `STRING` | [A]城市名称 |
| `dish_id` | `STRING` | [A]菜品ID |
| `dish_name` | `STRING` | [A]菜品名称 |
| `dish_code` | `STRING` | [A]菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_type_parent_name` | `STRING` | [A]菜品大类名称 |
| `dish_type_parent_code` | `STRING` | [A]菜品分类ID |
| `dish_type_children_name` | `STRING` | [A]菜品分类名称 |
| `dish_type_children_code` | `STRING` | [A]菜品分类编码 |
| `dish_type` | `STRING` |  |
| `standard_id` | `STRING` | [A]规格ID |
| `standard_name` | `STRING` | [A]规格名称 |
| `unit` | `STRING` | [A]菜品单位 |
| `dish_price` | `DECIMAL(38,18)` |  |
| `task_id` | `STRING` | 活动id |
| `task_receive_time` | `DATETIME` | 活动接收时间 |
| `task_name` | `STRING` | 活动名称 |
| `task_price` | `DECIMAL(20,8)` | 动促活动的售价 |
| `discount_price` | `DECIMAL(20,8)` | 单品优惠金额 |
| `inventory` | `BIGINT` | 活动菜品库存总量 |
| `sale_quantity` | `DECIMAL(38,18)` | [A]出品数量 |
| `ori_sale_money` | `DECIMAL(38,18)` | 原始出品金额 |
| `task_sale_money` | `DECIMAL(38,18)` | 活动出品金额 |
| `discount_sale_money` | `DECIMAL(20,8)` | 出品优惠金额 |
| `retreat_quantity` | `DECIMAL(38,18)` | [A]退菜数量 |
| `retreat_money` | `DECIMAL(38,18)` | [A]退菜金额 |
| `gift_quantity` | `DECIMAL(38,18)` | [A]赠菜数量 |
| `gift_money` | `DECIMAL(38,18)` | [A]赠菜金额 |
| `coupon_quantity` | `DECIMAL(38,18)` | [A]使用优惠券菜品数量 |
| `coupon_money` | `DECIMAL(38,18)` | [A]使用优惠券菜品金额 |
| `free_quantity` | `DECIMAL(38,18)` | [A]数量 |
| `free_money` | `DECIMAL(38,18)` | [A]已上数量 |
| `pay_quantity` | `DECIMAL(38,18)` | [A]实收数量 |
| `pay_money` | `DECIMAL(38,18)` | [A]实收金额 |
| `avg_bill_discount_money` | `DECIMAL(38,18)` | [A]积分分摊优惠金额 |
| `ignore_money` | `DECIMAL(38,18)` | [A]系统自动抹零分摊金额 |
| `gift_card_money` | `DECIMAL(38,18)` | [A]赠卡金额 |
| `dish_discount_money` | `DECIMAL(38,18)` | [A]折扣分摊前 |
| `dish_discount_money_ft` | `DECIMAL(38,18)` | [A]折扣分摊后 |
| `shop_table_num` | `DECIMAL(38,18)` | [A]门店该天桌数 |
| `income_exp_promotion` | `DECIMAL(38,18)` | [A]菜品净收入分摊前 |
| `income_exp_promotion_ft` | `DECIMAL(38,18)` | [A]菜品净收入分摊后 |
| `income_exp_promotion_tax` | `DECIMAL(38,18)` | [A]菜品税额 |
| `income_exp_promotion_net` | `DECIMAL(38,18)` | [A]菜品净额 |
| `busi_table_cou` | `BIGINT` | 活动桌数 |
| `recommend_quantity` | `BIGINT` | 推荐数量 |
| `expire_quantity` | `BIGINT` | 超保数量 |
| `dish_rate` | `DECIMAL(38,18)` |  |
| `sale_status` | `STRING` |  |
| `store_type` | `STRING` | 是否大陆 |
| `is_ontask` | `STRING` | 是否活动中 |
| `dr` | `STRING` |  |
| `etl_time` | `STRING` |  |
| `real_dish_quantity` | `BIGINT` | 实际确认数量 |
| `complete_quantity` | `BIGINT` | 完成数量 |
| `adjust_reason` | `STRING` | 调整原因 |
| `status` | `STRING` |  |
| `store_status_name` | `STRING` |  |
| `type` | `STRING` | 动促活动类型 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
