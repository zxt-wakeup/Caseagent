# argo_2.dwd_algo_material_strategy_optimize_df

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | pos的门店id |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_id` | `STRING` | 物料类别 |
| `parent_category_name` | `STRING` | 物料类别名称 |
| `biz_date` | `STRING` | 业务日期 |
| `material_qty` | `FLOAT` | 预测销量 |
| `is_rate_30` | `DOUBLE` | 历史一个月采纳率 |
| `is_low_rate` | `INT` | 是否低采纳率0.3 |
| `avg_sale` | `DOUBLE` | 近7日均销 |
| `inventory` | `DOUBLE` | 海豹库存 |
| `order_date_real_order` | `DOUBLE` | 订货日实际下单数 |
| `is_trust_1` | `INT` | 库存大于3倍参考日均销并定1倍参考日均销 |
| `inventory_date` | `STRING` | 最近盘点日期 |
| `days_difference` | `INT` | 距上次盘点天数 |
| `safe_day` | `STRING` | 保质期 |
| `is_safe_difference` | `INT` | 短保质期未盘点 |
| `is_inventory_trust` | `INT` | 库存是否可信 |
| `is_short_article` | `INT` | 是否超短保品 |
| `order_count` | `STRING` | 历史一个月高频下单数量 |
| `order_details` | `STRING` | 历史一个月下单明细数量 |
| `is_low_sales` | `INT` | 是否低销品 |
| `unit_no` | `STRING` | 门店近期开货单位编码 |
| `unit_name` | `STRING` | 门店近期开货单位名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
