# argo_2.dwd_strategy_inputdata_merge_hf

## 来源任务
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`
- `knowledge/code/ads_check_strategy_log_di.sql`
- `knowledge/code/ads_scm_consumables_inventory_type_df.sql`
- `knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_shelflife_rel_df.sql`
- `knowledge/code/ads_scm_recent_change_tag_df.sql`
- `knowledge/code/ads_scm_short_items_flag_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_strategy_final_date_df.sql`
- `knowledge/code/dwd_strategy_inputdata_merge_hf.sql`
- `knowledge/code/dws_algo_material_recommend_cutoff_df.sql`
- `knowledge/code/run_store1.py`
- `knowledge/code/run_store2.py`
- `knowledge/code/run_store3.py`
- `knowledge/code/run_store4.py`
- `knowledge/code/run_store5.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店编码 |
| `store_old_code` | `STRING` | 旧门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `store_status_code` | `DOUBLE` | 门店状态 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_base_unit_code` | `STRING` | 单位编码 |
| `material_base_unit_name` | `STRING` | 单位名称 |
| `category_id` | `STRING` | 类别id |
| `category_name` | `STRING` | 类别名称 |
| `parent_category_id` | `STRING` | 父类别id |
| `parent_category_name` | `STRING` | 父类别名称 |
| `stock_days` | `BIGINT` | 库存天数 |
| `work_time` | `DOUBLE` |  |
| `city_name` | `STRING` | 城市名称 |
| `sap_store_id` | `STRING` | SAP门店id |
| `spec` | `STRING` | 客户商品关系 |
| `safe_day` | `STRING` | 安全库存天数 |
| `logistic` | `STRING` | leadtime提前期 |
| `bom` | `STRING` | bom结构 |
| `receive` | `DOUBLE` | 今日入库 |
| `sell` | `DOUBLE` | 今日出库 |
| `recommend_list` | `STRING` | 最近四天实际下单 |
| `sale_out_list` | `STRING` | 最近四天实际出库 |
| `inventory` | `FLOAT` | 实时库存（8/12） |
| `material_unit_x` | `STRING` | 实时库存单位 |
| `trans_inventory` | `STRING` | 在途库存信息json,包含可替换物料集 |
| `out_sale` | `FLOAT` | 昨日销售出库 |
| `residue` | `FLOAT` | 剩余库存 |
| `fc_list` | `STRING` | 预测列表 |
| `busi_date` | `STRING` | 成品菜-业务日期 |
| `qty_add` | `DOUBLE` | 成品菜加量 |
| `up_ratio` | `DOUBLE` | 成品菜加量比例 |
| `moq` | `DOUBLE` | 成品菜最小起订量 |
| `real_inventory` | `DOUBLE` | 11点实时库存 |
| `material_unit_y` | `STRING` | 实时库存单位 |
| `is_rate_30` | `DOUBLE` | 历史一个月采纳 |
| `order_date_real_order_11add` | `DOUBLE` | 订货日实际下单 |
| `is_inventory_trust` | `INT` | 库存是否可信（1.上次盘点天数<安全库存天数， 或 2.（库存>3*七日均销 且 昨日下单>七日均销） ）短保品兜底 |
| `is_short_article` | `INT` | 是否超短保品 |
| `order_count` | `STRING` | 历史一个月高频下单数量 |
| `order_details` | `STRING` | 历史一个月下单明细 |
| `unit_no` | `STRING` | 门店近期开货单位编码 |
| `dish_status` | `STRING` | 物料对应的菜品售卖状态 |
| `avg_hight_dailysales` | `DOUBLE` | 高峰日均销 |
| `avg_low_dailysales` | `DOUBLE` | 低峰日均销 |
| `max_qty` | `DOUBLE` | 30天最高销量 |
| `open_num_today` | `FLOAT` | 昨日开货 |
| `date_type_list` | `STRING` | 日期属性 |
| `max_30_in` | `STRING` | 30天最大开货量 |
| `recommend_abnormal_flag` | `STRING` | 异常修正标识 |
| `recommend_diff` | `STRING` | 昨日开货偏差 |
| `learning_about_humanity` | `STRING` | 优秀门店周转天数 |
| `inventory_y` | `DOUBLE` | 库存是否可信（最近7天是否有盘点） |
| `order_real_json` | `STRING` | 近2周下单习惯 |
| `order_real_rate` | `STRING` | 近2周下单习惯占比 |
| `order_date_real_order` | `STRING` | 偏好下单数 |
| `material_sale` | `STRING` | 物料销售情况（七日均销、14日均销json） |
| `new_material_flag` | `STRING` | 物料新品标识 |
| `new_material_json` | `STRING` | 新品昨日销量 |
| `proportion` | `DOUBLE` | 分子/分母，比例 |
| `recommendnum` | `INT` | 冷冻兜底推荐数 |
| `hecha_group` | `STRING` | 冷冻兜底核查分组标签 |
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
| `order_freq` | `STRING` | 开货频率 |
| `supplier` | `STRING` | 供应商 |
| `cutoff_flag` | `INT` | 早截单标志 |
| `max_target_inventory` | `STRING` | 最大目标库存  |
| `min_target_inventory` | `STRING` | 最小目标库存  |
| `a_1` | `STRING` | 系数a1  |
| `a_2` | `STRING` | 系数a2  |
| `a_3` | `STRING` | 系数a3  |
| `a_4` | `STRING` | 系数a4  |
| `b_1_1` | `STRING` | 系数b11  |
| `b_1_2` | `STRING` | 系数b12  |
| `b_2_1` | `STRING` | 2.1  |
| `b_2_2` | `STRING` | 2.2  |
| `c_1_1` | `STRING` | 1.1  |
| `c_1_2` | `STRING` | 1.2  |
| `primers_hood_json` | `STRING` |  |
| `upper_coefficients` | `STRING` | 上系数  |
| `lower_coefficient_1` | `STRING` | 下系数1  |
| `lower_coefficient_2` | `STRING` | 下系数2  |
| `lower_coefficient_3` | `STRING` | 下系数3  |
| `lower_coefficients` | `STRING` | 下系数  |
| `upper_coefficient_1` | `STRING` | 系数1  |
| `upper_coefficient_2` | `STRING` | 系数2  |
| `upper_coefficient_3` | `STRING` | 系数3  |
| `round_unit_code` | `STRING` | 单位代码  |
| `round_safe` | `STRING` | 安全库存  |
| `round_threshold` | `STRING` | 阈值  |
| `inventory_level` | `STRING` | 库存级别  |
| `inventory_level_unit` | `STRING` | 库存级别单位  |
| `inventory_level_unit_code` | `STRING` | 库存级别单位代码  |
| `order_num` | `STRING` | 订单数量  |
| `order_type` | `STRING` | 订单类型  |
| `order_num_unit` | `STRING` | 订单数量单位  |
| `order_num_unit_code` | `STRING` | 订单数量单位代码  |
| `_low_peakordercoefficient` | `STRING` | 低峰系数  |
| `_high_peakordercoefficient` | `STRING` | 高蜂系数  |
| `safe_min_cot` | `STRING` | 安全最小库存  |
| `safe_max_cot` | `STRING` | 安全最大库存  |
| `is_deal_busi_day` | `STRING` | 是否处理业务日  |
| `day_nums` | `STRING` | 天数  |
| `special_material_dosage_json` | `STRING` | 特殊物料用量json  |
| `shelf_life` | `STRING` | 保质期  |
| `open_quantity` | `STRING` | 开箱数量  |
| `base_unit_code` | `STRING` | 基本单位代码  |
| `sales_inventory` | `DOUBLE` | 销售日期初库存 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
