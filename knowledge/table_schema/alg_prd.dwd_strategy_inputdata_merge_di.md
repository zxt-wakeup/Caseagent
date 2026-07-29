# alg_prd.dwd_strategy_inputdata_merge_di

## 来源任务
- `knowledge/code/run_store1.py`
- `knowledge/code/run_store2.py`
- `knowledge/code/run_store3.py`
- `knowledge/code/run_store4.py`
- `knowledge/code/run_store5.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_name` | `STRING` |  |
| `category_id` | `STRING` |  |
| `category_name` | `STRING` |  |
| `parent_category_id` | `STRING` |  |
| `parent_category_name` | `STRING` |  |
| `material_base_unit_code` | `STRING` |  |
| `material_base_unit_name` | `STRING` |  |
| `stock_days` | `BIGINT` |  |
| `work_time` | `DOUBLE` |  |
| `city_name` | `STRING` |  |
| `sap_store_id` | `STRING` |  |
| `shop_name` | `STRING` |  |
| `store_status_code` | `DOUBLE` |  |
| `store_code` | `STRING` |  |
| `logistic` | `STRING` |  |
| `bom` | `STRING` |  |
| `receive` | `DOUBLE` |  |
| `sell` | `DOUBLE` |  |
| `spec` | `STRING` |  |
| `order_freq` | `STRING` |  |
| `dish_status` | `STRING` |  |
| `avg_hight_dailysales` | `DOUBLE` |  |
| `avg_low_dailysales` | `DOUBLE` |  |
| `max_qty` | `DOUBLE` |  |
| `open_num_today` | `FLOAT` |  |
| `date_type_list` | `STRING` |  |
| `max_30_in` | `STRING` |  |
| `recommend_abnormal_flag` | `STRING` |  |
| `recommend_diff` | `STRING` |  |
| `learning_about_humanity` | `STRING` |  |
| `inventory_y` | `DOUBLE` |  |
| `order_real_json` | `STRING` |  |
| `order_real_rate` | `STRING` |  |
| `order_date_real_order` | `STRING` |  |
| `fc_list` | `STRING` |  |
| `material_sale` | `STRING` |  |
| `safe_day` | `STRING` |  |
| `recommend_list` | `STRING` |  |
| `sale_out_list` | `STRING` |  |
| `inventory` | `FLOAT` |  |
| `material_unit_x` | `STRING` |  |
| `trans_inventory` | `STRING` |  |
| `out_sale` | `FLOAT` |  |
| `residue` | `FLOAT` |  |
| `proportion` | `DOUBLE` |  |
| `stockpile_type` | `STRING` |  |
| `thaw_time` | `STRING` |  |
| `is_rate_30` | `DOUBLE` |  |
| `order_date_real_order_11add` | `DOUBLE` |  |
| `is_inventory_trust` | `INT` |  |
| `is_short_article` | `INT` |  |
| `order_count` | `STRING` |  |
| `order_details` | `STRING` |  |
| `unit_no` | `STRING` |  |
| `busi_date` | `STRING` |  |
| `qty_add` | `DOUBLE` |  |
| `up_ratio` | `DOUBLE` |  |
| `moq` | `DOUBLE` |  |
| `order_result_manual` | `DOUBLE` |  |
| `new_material_flag` | `STRING` |  |
| `new_material_json` | `STRING` |  |
| `short_black` | `INT` |  |
| `supplier` | `STRING` |  |
| `min_spec` | `STRING` |  |
| `min_unit` | `STRING` |  |
| `real_inventory` | `DOUBLE` |  |
| `material_unit_y` | `STRING` |  |
| `cutoff_flag` | `INT` |  |
| `max_target_inventory` | `STRING` |  |
| `min_target_inventory` | `STRING` |  |
| `a_1` | `STRING` |  |
| `a_2` | `STRING` |  |
| `a_3` | `STRING` |  |
| `a_4` | `STRING` |  |
| `b_1_1` | `STRING` |  |
| `b_1_2` | `STRING` |  |
| `b_2_1` | `STRING` |  |
| `b_2_2` | `STRING` |  |
| `c_1_1` | `STRING` |  |
| `c_1_2` | `STRING` |  |
| `primers_hood_json` | `STRING` |  |
| `upper_coefficients` | `STRING` |  |
| `lower_coefficient_1` | `STRING` |  |
| `lower_coefficient_2` | `STRING` |  |
| `lower_coefficient_3` | `STRING` |  |
| `lower_coefficients` | `STRING` |  |
| `upper_coefficient_1` | `STRING` |  |
| `upper_coefficient_2` | `STRING` |  |
| `upper_coefficient_3` | `STRING` |  |
| `round_unit_code` | `STRING` |  |
| `round_safe` | `STRING` |  |
| `round_threshold` | `STRING` |  |
| `inventory_level` | `STRING` |  |
| `inventory_level_unit` | `STRING` |  |
| `inventory_level_unit_code` | `STRING` |  |
| `order_num` | `STRING` |  |
| `order_type` | `STRING` |  |
| `order_num_unit` | `STRING` |  |
| `order_num_unit_code` | `STRING` |  |
| `_low_peakordercoefficient` | `STRING` |  |
| `_high_peakordercoefficient` | `STRING` |  |
| `safe_min_cot` | `STRING` |  |
| `safe_max_cot` | `STRING` |  |
| `is_deal_busi_day` | `STRING` |  |
| `day_nums` | `STRING` |  |
| `special_material_dosage_json` | `STRING` |  |
| `shelf_life` | `STRING` |  |
| `open_quantity` | `STRING` |  |
| `base_unit_code` | `STRING` |  |
| `recommendnum` | `INT` |  |
| `hecha_group` | `STRING` |  |
| `onthewaynum` | `STRING` | 非日配期初库存 |
| `day_diff` | `STRING` | 非日配备货天数 |
| `ord_way` | `STRING` | 参考订货or均销法 |
| `fruit_order_type` | `STRING` | 冷藏、短保、早截单 |
| `spec_order_unit` | `STRING` | 大小单位 |
| `target_inventory` | `DOUBLE` | 目标库存 |
| `base_recommend1` | `DOUBLE` | 基本推荐量 |
| `base_recommend_count` | `DOUBLE` | 基本推荐量的历史推荐次数 |
| `his_recommend` | `DOUBLE` | 历史推荐量 |
| `his_recommend_count` | `DOUBLE` | 历史推荐次数 |
| `high_hist_sales` | `DOUBLE` | 最近一个非节假日高峰销量 |
| `low_hist_sales` | `DOUBLE` | 最近一个非节假日低峰销量 |
| `max_sales` | `DOUBLE` | MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量) |
| `final_inventory` | `STRING` | 小料台目标库存 |
| `if_clutter` | `STRING` | 是否小料台物料 |
| `sales_inventory` | `DOUBLE` | 销售日期初库存 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
