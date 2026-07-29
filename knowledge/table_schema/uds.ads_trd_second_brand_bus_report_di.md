# uds.ads_trd_second_brand_bus_report_di

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/ads_yq_store_table_min_max_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `adb_time` | `STRING` |  |
| `data_time` | `DATETIME` |  |
| `busi_date` | `STRING` | 业务日期 |
| `busi_type` | `STRING` | 经营类型分类 |
| `brand_name` | `STRING` | 品牌名称 |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `tabs_num` | `STRING` | 餐位数/桌子数 |
| `orig_total` | `DOUBLE` | 应收金额(含税) |
| `orig_total_in` | `DOUBLE` | 应收金额(堂食)(含税) |
| `orig_total_out` | `DOUBLE` | 应收金额(外卖)(含税) |
| `orig_total_self` | `DOUBLE` | 应收金额(自提)(含税) |
| `orig_total_takeaway` | `DOUBLE` | 应收金额(外带)(含税) |
| `orig_total_morning_market` | `DOUBLE` | 应收金额(早市)(含税) |
| `orig_total_noon_market` | `DOUBLE` | 应收金额(午市)(含税) |
| `orig_total_evening_market` | `DOUBLE` | 应收金额(晚市)(含税) |
| `orig_total_night_market` | `DOUBLE` | 应收金额(夜市)(含税) |
| `orig_total_group` | `DOUBLE` | 应收金额(团餐)(含税) |
| `income_total` | `DOUBLE` | 实收金额(含税) |
| `income_total_in` | `DOUBLE` | 实收金额(堂食)(含税) |
| `income_total_out` | `DOUBLE` | 实收金额(外卖)(含税) |
| `income_total_self` | `DOUBLE` | 实收金额(自提)(含税) |
| `income_total_takeaway` | `DOUBLE` | 实收金额(外带)(含税) |
| `income_total_morning_market` | `DOUBLE` | 实收金额(早市)(含税) |
| `income_total_noon_market` | `DOUBLE` | 实收金额(午市)(含税) |
| `income_total_evening_market` | `DOUBLE` | 实收金额(晚市)(含税) |
| `income_total_night_market` | `DOUBLE` | 实收金额(夜市)(含税) |
| `income_total_group` | `DOUBLE` | 实收金额(团餐)(含税) |
| `discount_money` | `DOUBLE` | 优惠金额 |
| `table_num_in` | `DOUBLE` | 营业桌数(堂食) |
| `people_qty_sub_add_order_in` | `DOUBLE` | 就餐人数(剔除加单)(堂食) |
| `bill_con_in` | `BIGINT` | 账单数量(堂食) |
| `bill_con_sub_add_order_in` | `BIGINT` | 账单数量(剔除加单)(堂食) |
| `bill_con_out` | `BIGINT` | 账单数量(外卖) |
| `bill_con_self` | `BIGINT` | 账单数量(自提) |
| `bill_con_takeaway` | `BIGINT` | 账单数量(外带) |
| `bill_con_morning_market` | `BIGINT` | 账单数量(早市) |
| `bill_con_noon_market` | `BIGINT` | 账单数量(午市) |
| `bill_con_evening_market` | `BIGINT` | 账单数量(晚市) |
| `bill_con_night_market` | `BIGINT` | 账单数量(夜市) |
| `bill_con_sub_add_order_morning_market` | `BIGINT` | 账单数量(剔除堂食加单)(早市) |
| `bill_con_sub_add_order_noon_market` | `BIGINT` | 账单数量(剔除堂食加单)(午市) |
| `bill_con_sub_add_order_evening_market` | `BIGINT` | 账单数量(剔除堂食加单)(晚市) |
| `bill_con_sub_add_order_night_market` | `BIGINT` | 账单数量(剔除堂食加单)(夜市) |
| `bill_con_group` | `BIGINT` | 账单数量(团餐) |
| `table_num_in_morning_market` | `DOUBLE` | 营业桌数(堂食)(早市) |
| `table_num_in_noon_market` | `DOUBLE` | 营业桌数(堂食)(午市) |
| `table_num_in_evening_market` | `DOUBLE` | 营业桌数(堂食)(晚市) |
| `table_num_in_night_market` | `DOUBLE` | 营业桌数(堂食)(夜市) |
| `etl_time` | `DATETIME` |  |
| `people_qty_sub_add_order_in_morning` | `DOUBLE` | 就餐人数(剔除加单)(堂食)(早市) |
| `people_qty_sub_add_order_in_noon` | `DOUBLE` | 就餐人数(剔除加单)(堂食)(午市) |
| `people_qty_sub_add_order_in_evening` | `DOUBLE` | 就餐人数(剔除加单)(堂食)(晚市) |
| `people_qty_sub_add_order_in_night` | `DOUBLE` | 就餐人数(剔除加单)(堂食)(夜市) |
| `orig_subtotal_pjp_in` | `DOUBLE` | 折前小计(应收)(堂食)(付费会员卡平价品) |
| `orig_subtotal_pjp_not_in` | `DOUBLE` | 折前小计(应收)(非堂食)(付费会员卡平价品) |
| `income_money_pjp_in` | `DOUBLE` | 收入金额(堂食)(付费会员卡平价品) |
| `income_money_pjp_not_in` | `DOUBLE` | 收入金额(非堂食)(付费会员卡平价品) |
| `seats_num` | `STRING` | 座位数(双指标) |
| `ds` | `STRING` | 分区字段 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区字段 |
