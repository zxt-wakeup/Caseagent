# udi.src_jxc_pos_pro_dish_list_detail_hi

## 来源任务
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `shop_id` | `STRING` | 门店ID |
| `company_id` | `STRING` | 商户ID |
| `table_bill_id` | `STRING` | 菜单编号 |
| `dish_id` | `STRING` | 菜品ID（此处为菜品ID，不是菜品关联ID） |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_price` | `DECIMAL(38,18)` | 菜品单价 |
| `member_price` | `DECIMAL(38,18)` | 会员价 |
| `cost_price` | `DECIMAL(38,18)` | 实际成本价格 |
| `unit` | `STRING` | 菜品单位 |
| `quantity` | `BIGINT` | 数量 |
| `actual_price` | `DECIMAL(38,18)` | 实际价格 |
| `dish_status` | `STRING` | 菜品状态: 原菜品详细状态 |
| `dish_abnormal_status` | `STRING` | [A]菜品异常状态:免单、折扣、奉送、退菜之一，互相覆盖，以最后为准 |
| `practice` | `STRING` | 菜品做法 |
| `remark` | `STRING` |  |
| `order_time` | `BIGINT` | 点菜时间 |
| `oper_type` | `STRING` | 操作类型:只记录“加菜”、“转台”等操作类型（即只记录在菜单中新增菜品时的操作） |
| `operator` | `STRING` | 操作人 |
| `served_quantity` | `BIGINT` | 已上数量 |
| `is_sync` | `BIGINT` | 是否已同步 |
| `dish_type` | `BIGINT` | 类型 ： 1-菜品 2-火锅 3-底料 |
| `standard_id` | `STRING` | 规格ID |
| `dish_relate_id` | `STRING` | 菜品关联ID |
| `dish_class_id` | `STRING` | 菜品分类ID |
| `service_charge_money` | `DECIMAL(38,18)` | 服务费分摊金额 |
| `parent_id` | `STRING` | 套餐和明细；锅底和底料关系； |
| `deliver_id` | `STRING` | 上菜员 |
| `cook_id` | `STRING` | 厨师 |
| `waiter_id` | `STRING` | 服务员 |
| `dish_standard_id` | `STRING` |  |
| `ts` | `BIGINT` |  |
| `dr` | `STRING` |  |
| `member_id` | `STRING` |  |
| `dish_discount_money` | `DECIMAL(38,18)` |  |
| `avg_bill_discount_money` | `DECIMAL(38,18)` |  |
| `ignore_money` | `DECIMAL(38,18)` | 自动抹零分摊金额 |
| `gift_card_money` | `DECIMAL(38,18)` | 赠卡金额 |
| `is_print` | `STRING` |  |
| `user_picture_url` | `STRING` |  |
| `customer_id` | `STRING` |  |
| `customer_name` | `STRING` |  |
| `dish_status_phone` | `STRING` |  |
| `temp_1` | `STRING` |  |
| `temp_2` | `STRING` |  |
| `temp_3` | `STRING` |  |
| `temp_4` | `STRING` |  |
| `temp_5` | `STRING` |  |
| `temp_6` | `STRING` |  |
| `temp_7` | `STRING` |  |
| `temp_8` | `STRING` |  |
| `temp_9` | `STRING` |  |
| `temp_10` | `STRING` |  |
| `gmttime` | `TIMESTAMP` |  |
| `gmttime2` | `TIMESTAMP` |  |
| `gmttime3` | `TIMESTAMP` |  |
| `change_pot_reason` | `STRING` | 加购原因，1替换清水锅，2替换其他锅，3打包外带 |
| `change_pot_detail_id` | `STRING` | 被替换的锅底详情ID |
| `time_food_size` | `DECIMAL(38,18)` | 称重菜数量 |
| `time_food_price` | `DECIMAL(38,18)` | 称重菜单价 |
| `tax_type` | `STRING` | 税类型1: 餐饮服务 \| 2: 销售商品 |
| `tax_type_code` | `STRING` | 税收分类编码 |
| `tax_rate` | `STRING` | 税率 |
| `tax_money` | `DECIMAL(38,18)` | 税金 |
| `start_cook_time` | `STRING` | 等叫起菜时间 |
| `start_cook_ts` | `BIGINT` | 等叫起菜时间戳 |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
