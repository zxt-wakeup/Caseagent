# edw_prd.dws_trd_dish_sale_shop_di

## 来源任务
- `knowledge/code/dwd_dish_level_ABC_df.sql`
- `knowledge/code/dwd_forecast_dish_basedata_df.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `dish_connect_stan_id` | `STRING` | 菜品维主键 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_id` | `STRING` | 规格id |
| `standard_name` | `STRING` | 规格名称 |
| `dish_type` | `STRING` | 菜品类型 |
| `dish_price` | `DECIMAL(38,18)` | 菜品价格 |
| `busi_date` | `STRING` | 业务日期 |
| `sale_quantity` | `DECIMAL(38,18)` | 出品数量 |
| `sale_money` | `DECIMAL(38,18)` | 出品金额 |
| `retreat_quantity` | `DECIMAL(38,18)` | 退菜数量 |
| `retreat_money` | `DECIMAL(38,18)` | 退菜金额 |
| `gift_quantity` | `DECIMAL(38,18)` | 赠菜数量 |
| `gift_money` | `DECIMAL(38,18)` | 赠菜金额 |
| `coupon_quantity` | `DECIMAL(38,18)` | 使用优惠券菜品数量 |
| `coupon_money` | `DECIMAL(38,18)` | 使用优惠券菜品金额 |
| `free_quantity` | `DECIMAL(38,18)` | 免单数量 |
| `free_money` | `DECIMAL(38,18)` | 免单金额 |
| `pay_quantity` | `DECIMAL(38,18)` | 实收数量 |
| `pay_money` | `DECIMAL(38,18)` | 实收金额 |
| `avg_bill_discount_money` | `DECIMAL(38,18)` | 积分分摊优惠金额 |
| `ignore_money` | `DECIMAL(38,18)` | 系统自动抹零分摊金额 |
| `gift_card_money` | `DECIMAL(38,18)` | 赠卡金额 |
| `dish_discount_money` | `DECIMAL(38,18)` | 折扣分摊前 |
| `dish_discount_money_ft` | `DECIMAL(38,18)` | 折扣分摊后 |
| `income_exp_promotion` | `DECIMAL(38,18)` | 菜品净收入分摊前 |
| `income_exp_promotion_ft` | `DECIMAL(38,18)` | 菜品净收入分摊后 |
| `income_exp_promotion_tax` | `DECIMAL(38,18)` | 菜品税额 |
| `income_exp_promotion_net` | `DECIMAL(38,18)` | 菜品净额 |
| `store_type` | `STRING` | 门店类型 |
| `etl_time` | `STRING` |  |
| `pt_time` | `STRING` |  |
| `order_quantity` | `STRING` | 订单数量 |
| `dish_full_name` | `STRING` | 菜品名称(标准) |
| `free_benefit_quantity` | `DOUBLE` | 黑海免费数量 |
| `free_benefit_money` | `DOUBLE` | 黑海权益金额 |
| `change_pot_quantity` | `DECIMAL(38,18)` | 替换锅底数量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
