# argo_2.dwd_small_start_inventory_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_forecast_dish_sale_data_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/ads_small_scm_should_inventory_bi_di.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `parent_category_name` | `STRING` | 物料分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `old_amount` | `STRING` | 期初库存 |
| `change_amount` | `STRING` | 期间使用量 |
| `so_far_amount` | `STRING` | 最近盘点至今收货数量_盘点后收货 |
| `so_far_real_qty` | `STRING` | 最近盘点至今营业桌数(不含计算日当日)_盘点后桌数 |
| `so_far_material_amount` | `STRING` | 最近盘点至今物料消耗量 |
| `new_amount` | `STRING` | 期末库存_最新盘点库存 |
| `change_time_old` | `STRING` | 期初日期 |
| `change_time_new` | `STRING` | 期末日期 |
| `t_day_qty` | `STRING` | T日预测桌数 |
| `t_bhts_qty` | `STRING` | 计算日至备货天数营业桌数（不含计算日当日） |
| `real_qty` | `STRING` | 期间营业总桌数 |
| `top_table` | `STRING` | 高峰桌数 |
| `low_table` | `STRING` | 低峰桌数 |
| `top_day` | `STRING` | 高峰天数 |
| `low_day` | `STRING` | 低峰天数 |
| `top_avg_table` | `STRING` | 高峰桌均 |
| `low_avg_table` | `STRING` | 低峰桌均 |
| `one_table_use` | `STRING` | 单桌使用量 |
| `start_date` | `STRING` | 备货开始日期 |
| `day_diff` | `STRING` | 备货天数 |
| `onthewaynum` | `STRING` | 实时在途 |
| `safe_day` | `STRING` | 保质期 |
| `calc_inventory` | `STRING` | 计算日理论库存 |
| `sales_inventory` | `STRING` | 销售日理论库存 |
| `found_inventory` | `STRING` | 基础目标库存 |
| `final_inventory` | `STRING` | 最终目标库存 |
| `theory_consume` | `DOUBLE` | 理论消耗 |
| `top_table2` | `STRING` | 单物料高峰 |
| `low_table2` | `STRING` | 单物料低峰 |
| `re_top_table2` | `STRING` | 物料集高峰 |
| `re_low_table2` | `STRING` | 物料集低峰 |
| `lg` | `STRING` | 策略类型 |
| `category_level2` | `STRING` | 策略路由 |
| `calc_inventory_out` | `STRING` | 计算日理论库存不含在途 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
