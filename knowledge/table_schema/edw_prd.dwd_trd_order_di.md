# edw_prd.dwd_trd_order_di

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_dish_open_time_ex_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/dwd_dish_hour_forecast_monitor_df.sql`
- `knowledge/code/dwd_dish_hour_proportion_df.sql`
- `knowledge/code/dwd_forecast_dish_package_new_df.sql`
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `order_dish_id` | `STRING` | 点菜下单id |
| `bill_no` | `STRING` | 账单编号 |
| `pos_id` | `STRING` | 账单id |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_unit` | `STRING` | 菜品单位 |
| `dish_status` | `STRING` | 菜品状态 |
| `dish_abnormal_status` | `STRING` | 菜品异常状态 |
| `order_time_ex` | `DATETIME` | 下单时间ex |
| `oper_type` | `STRING` | 操作类型 |
| `operator` | `STRING` | 操作人 |
| `dish_type` | `STRING` | 菜品类型 |
| `parent_id` | `STRING` | 父节点id |
| `is_combo_detail` | `STRING` | 是否套餐明细(N否Y是明细) |
| `practice` | `STRING` | 菜品口味 |
| `open_time_ex` | `STRING` | 开台时间ex |
| `schedule_id` | `STRING` | 班次id |
| `schedule_name` | `STRING` | 班次名称 |
| `actual_price` | `DOUBLE` | 实际价格 |
| `service_charge_money` | `DOUBLE` | 服务费分摊金额 |
| `dish_discount_money` | `DOUBLE` | 折扣金额 |
| `avg_bill_discount_money` | `DOUBLE` | 平均账单金额 |
| `ignore_money` | `DOUBLE` | 自动抹零分摊金额 |
| `quantity` | `BIGINT` | 菜品数量 |
| `dish_price` | `DOUBLE` | 菜品单价 |
| `member_price` | `DOUBLE` | 会员价 |
| `cost_price` | `DOUBLE` | 实际成本价格 |
| `dish_id` | `STRING` | 菜品id |
| `table_id` | `STRING` | 桌位id |
| `is_diy` | `STRING` | 是否私人定制 |
| `is_free` | `STRING` | 是否奉送 |
| `order_dish_time_ex` | `DATETIME` | 点菜时间ex |
| `order_time` | `STRING` | 下单时间 |
| `open_time` | `STRING` | 开台时间 |
| `order_dish_time` | `BIGINT` | 点菜时间 |
| `shop_country` | `STRING` | 门店所属国家 |
| `busi_date` | `STRING` | 业务日期 |
| `store_code` | `STRING` | 店铺ID |
| `store_name` | `STRING` | 店铺名称 |
| `dish_connect_stan_id` | `STRING` | 菜品ID |
| `pos_store_id` | `STRING` | 门店ID |
| `mbr_id` | `STRING` | 会员id |
| `waiter_id` | `STRING` | 服务员 |
| `gift_card_money` | `STRING` | 赠卡金额 |
| `give_employee_name` | `STRING` | 奉送服务员名称 |
| `give_employee_no` | `STRING` | 奉送服务员id |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `dish_full_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `change_pot_reason` | `STRING` | 加购原因，1替换清水锅，2替换其他锅，3打包外带 |
| `change_pot_detail_id` | `STRING` | 被替换的锅底详情ID |
| `tax_type` | `STRING` | 税类型1: 餐饮服务 \| 2: 销售商品 |
| `tax_type_code` | `STRING` | 税收分类编码 |
| `tax_rate` | `STRING` | 税率 |
| `tax_money` | `STRING` | 税金 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
