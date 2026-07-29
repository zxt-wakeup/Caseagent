# uds.ads_itm_dish_rate_detail_di

## 来源任务
- `knowledge/code/ads_argo_dish_profit_abcde_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `adb_time` | `STRING` | 业务时间 |
| `data_time` | `DATETIME` | 数据时间 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_type_parent_code` | `STRING` | 菜品大类编码 |
| `dish_type_parent_name` | `STRING` | 菜品大类名称 |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `dish_type_children_name` | `STRING` | 菜品小类名称 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `standard_name` | `STRING` | 规格名称 |
| `unit_name` | `STRING` | 单位名称 |
| `order_source` | `STRING` | 订单来源 |
| `sale_money` | `DOUBLE` | 出品金额 |
| `pay_money` | `DOUBLE` | 实收金额 |
| `sale_quantity` | `DOUBLE` | 销售数量 |
| `actual_sale_price_ti` | `DOUBLE` | 实际销售价 |
| `actual_sale_price` | `DOUBLE` | 不含税销售价 |
| `actual_dish_cost` | `DOUBLE` | 实际总成本 |
| `theory_dish_cost` | `DOUBLE` | 理论总成本 |
| `actual_cost_price` | `DOUBLE` | 实际成本价 |
| `theory_cost_price` | `DOUBLE` | 理论成本价 |
| `actual_gross_profit_rate` | `DOUBLE` | 实际毛利率 |
| `theory_gross_profit_rate` | `DOUBLE` | 理论毛利率 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `consumption_rate` | `DOUBLE` | 菜品税率 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
