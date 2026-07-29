# udi.ods_pos_rep_dish_sale_shop_df

## 来源任务
- `knowledge/code/ads_argo_dish_profit_abcde_di.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_num_df.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `areas_id` | `STRING` | 市ID |
| `areas_name` | `STRING` | 城市名称 |
| `dish_id` | `STRING` | 菜品ID |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_parent_class` | `STRING` | 菜品大类名称 |
| `dish_class_id` | `STRING` | 菜品分类ID |
| `dish_class_name` | `STRING` | 菜品分类名称 |
| `dish_class_code` | `STRING` | 菜品分类编码 |
| `dish_type` | `STRING` |  |
| `standard_id` | `STRING` | 规格ID |
| `standard_name` | `STRING` | 规格名称 |
| `unit` | `STRING` | 菜品单位 |
| `dish_price` | `DOUBLE` |  |
| `sale_quantity` | `DOUBLE` | 出品数量 |
| `sale_money` | `DOUBLE` | 出品金额 |
| `retreat_quantity` | `DOUBLE` | 退菜数量 |
| `retreat_money` | `DOUBLE` | 退菜金额 |
| `gift_quantity` | `DOUBLE` | 赠菜数量 |
| `gift_money` | `DOUBLE` | 赠菜金额 |
| `free_quantity` | `DOUBLE` | 数量 |
| `free_money` | `DOUBLE` | 已上数量 |
| `pay_quantity` | `DOUBLE` | 实收数量 |
| `pay_money` | `DOUBLE` | 实收金额 |
| `busi_date` | `STRING` | 点菜日期 |
| `avg_bill_discount_money` | `DOUBLE` | 积分分摊优惠金额 |
| `ignore_money` | `DOUBLE` | 系统自动抹零分摊金额 |
| `gift_card_money` | `DOUBLE` | 赠卡金额 |
| `dish_discount_money` | `DOUBLE` | 折扣分摊 |
| `shop_table_num` | `DOUBLE` | 门店该天桌数 |
| `sale_product_money` | `DOUBLE` | 菜品净收入 |
| `tax` | `DOUBLE` | 菜品税额 |
| `net` | `DOUBLE` | 菜品净额 |
| `dish_rate` | `DOUBLE` |  |
| `exchange_rate` | `DOUBLE` |  |
| `ts` | `BIGINT` |  |
| `create_time` | `BIGINT` |  |
| `sale_status` | `STRING` |  |
| `company_id` | `STRING` |  |
| `company_name` | `STRING` |  |
| `dr` | `STRING` |  |
| `is_mainland` | `STRING` | 是否大陆 |
| `coupon_quantity` | `DOUBLE` | 使用优惠券菜品数量 |
| `coupon_money` | `DOUBLE` | 使用优惠券菜品金额 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
