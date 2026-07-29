# argo_2.ads_algo_material_recommend_check_df

## 来源任务
- `knowledge/code/ads_algo_material_recommend_check_df.sql`
- `knowledge/code/ads_argo_intel_ratio_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/ads_check_strategy_log_di.sql`
- `knowledge/code/ads_jxc_dish_sales_analysis_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/ads_jxc_table_sales_analysis_df.sql`
- `knowledge/code/ads_scm_consumables_inventory_type_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`
- `knowledge/code/de_feishu_push_check_data_hf.py`
- `knowledge/code/de_feishu_push_sealstock_success_hf.py`
- `knowledge/code/de_scm_sales_order_task_inform_pushed_inspect_data.py`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`
- `knowledge/code/dwd_jxc_store_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `city_name` | `STRING` | 城市 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `parent_category_name` | `STRING` | 一级分类 |
| `parent_category_id` | `STRING` | 一级分类编码 |
| `category_name` | `STRING` | 二级分类 |
| `category_id` | `STRING` | 二级分类编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `real_qty_last5` | `BIGINT` | T-5日实际营业桌数 |
| `open_num_last7` | `DOUBLE` | T-7日实际开货数量 |
| `forecast_qty_2` | `BIGINT` | T+2日预计桌数 |
| `recommendnum` | `DOUBLE` | T日推荐开货数量 |
| `sorting_inventory` | `DOUBLE` | T日盘点数 |
| `change_amount` | `DOUBLE` | T日盘差 |
| `sorting_inventory_last1` | `DOUBLE` | T-1日盘点数 |
| `change_amount_last1` | `DOUBLE` | T-1日盘差 |
| `open_num_low` | `DOUBLE` | 低峰日均开货量 |
| `open_num_high` | `DOUBLE` | 高峰日均开货量 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位 |
| `safe_inventory` | `DOUBLE` | 安全库存 |
| `surplus_available_stock` | `DOUBLE` | 计算时库存 |
| `version` | `STRING` | 版本号 |
| `business_type` | `STRING` | 是否直送 |
| `divides` | `STRING` | ABC品 |
| `safe_day` | `INT` | 安全天数 |
| `add_last1` | `DOUBLE` | T-1到货 |
| `reduce_last1` | `DOUBLE` | T-1出库 |
| `sell_num` | `DOUBLE` | T&T+1理论出库数量 |
| `trans_inventory_all` | `DOUBLE` | 在途库存 |
| `sell_num_low` | `DOUBLE` | 低峰销量 |
| `sell_num_hight` | `DOUBLE` | 高峰销量 |
| `safe_inventory_avg` | `DOUBLE` | 周转需求库存 |
| `forecast_inventory_avg` | `DOUBLE` | 预估可用库存 |
| `recommendnum_hc` | `DOUBLE` | 核查开货数量 |
| `status` | `INT` | 数据状态 |
| `real_calc_sell` | `DOUBLE` | 今日实际出库 |
| `forecast` | `STRING` | 预测值 |
| `recommendnum_1` | `DOUBLE` | 推荐数量 |
| `recommendunit` | `STRING` | 推荐单位 |
| `max_qty` | `DOUBLE` | 近30天最大日出库 |
| `shop_id` | `STRING` |  |
| `source_code` | `STRING` |  |
| `real_inventory` | `DOUBLE` | 真实库存 |
| `receive` | `DOUBLE` | 今日领用 |
| `trans_inventory_all_real` | `DOUBLE` | 实时在途 |
| `trans_inventory_today` | `DOUBLE` | 今日在途 |
| `trans_inventory_tomorrow` | `DOUBLE` | 今日开货 |
| `material_replace_code` | `STRING` | 物料替换关系 |
| `is_short_sku` | `DOUBLE` | 是否短保品 |
| `expiration_date` | `DOUBLE` | 保质期 |
| `max_inventory_date` | `STRING` | 最近盘点日 |
| `date_of_stocking` | `STRING` | 合计开货天数 |
| `non_daily_leading_time` | `STRING` | 非日配到货天数 |
| `recent_order_forbid_date_cnt` | `STRING` | 备货天数 |
| `inventory_level` | `STRING` | 库存水位线 |
| `store_delivery_type` | `STRING` | 门店类型 |
| `order_type` | `STRING` | 订货方式 |
| `hood_sign` | `STRING` | 是否兜底策略 |
| `deliver_date` | `STRING` | 预计交货日期 |
| `short_insurance_inventory` | `DOUBLE` | 短保品理论库存 |
| `leading_time` | `STRING` | 备货周期 |
| `sell_num_avg_today` | `DOUBLE` | T日高低峰参考均销量 |
| `sell_num_avg_tomorrow` | `DOUBLE` | T+1日高低峰参考均销量 |
| `sell_num_avg_after_tomorrow` | `DOUBLE` | T+2日高低峰参考均销量 |
| `sell_num_avg_yesterday` | `DOUBLE` | T-1日高低峰参考均销量 |
| `sell_num_avg_begin_inventory` | `DOUBLE` | 销售日期初量(销量用均值) |
| `sell_num_avg_sellday` | `DOUBLE` | 销售日高低峰销量 |
| `trans_sell_num_avg` | `DOUBLE` | 在途周期消耗量 |
| `spec_proportion` | `DOUBLE` | 开货规格 |
| `real_order_num` | `DOUBLE` | 最终订货量 |
| `min_target_inventory` | `DOUBLE` | 最小目标库存 |
| `max_target_inventory` | `DOUBLE` | 最大目标库存 |
| `is_weekend` | `STRING` | 日期性质 |
| `redeuce_today` | `STRING` | T日出库 |
| `is_thaw_time` | `STRING` | 是否解冻品 |
| `is_chao_ma` | `STRING` | 是否抄码品 |
| `forecast_today` | `STRING` | 今日预测 |
| `forecast_tomorrow` | `STRING` | 明日预测 |
| `forecast_after_tomorrow` | `STRING` | 后日预测 |
| `rule_value` | `STRING` | 核查规则 |
| `beginning_inventory` | `STRING` | 期初库存 |
| `data_id` | `STRING` | 唯一主键 |
| `next_order_date` | `STRING` | 非日配门店下个订货日 |
| `is_order_day` | `STRING` | 今日是否开货 |
| `sales_days` | `STRING` | 售卖天数 |
| `is_open_gyl` | `STRING` | 物料是否可开货 |
| `is_sale` | `STRING` | 菜品是否下架 |
| `recommendunitcode` | `STRING` | 推荐单位编码 |
| `turnover_day` | `STRING` | 理论周转天数（理论期初/高低峰销量） |
| `data_status` | `STRING` |  |
| `replace_material_status` | `STRING` | 正常，异常，该物料未配置替换物料集 |
| `area` | `STRING` | 仓信息 |
| `order_inspection` | `STRING` | 订货数据检测结果 |
| `is_distribute` | `STRING` | 数据是否下发核查表 |
| `if_manual_buffer` | `STRING` | 预测干预情况 |
| `forecast_today_4` | `STRING` | 订货日第4天预测 |
| `forecast_today_5` | `STRING` | 订货日第5天预测 |
| `forecast_today_6` | `STRING` | 订货日第6天预测 |
| `forecast_today_7` | `STRING` | 订货日第7天预测 |
| `forecast_yesterday` | `STRING` | 订货日昨天预测（昨天为销售日时出的预测） |
| `calc_date_sale_log` | `STRING` | 订货日未来7天参考日均销量 |
| `foc_rate` | `STRING` | 未来销量波动情况 |
| `hood_order_type` | `STRING` | 短保品订货标识 |
| `order_real_json` | `STRING` | 短保品近期下单数 |
| `min_quantity` | `STRING` | 最小起订量 |
| `final_date` | `STRING` |  |
| `limit_quantity_day` | `STRING` | 每日限购数量 |
| `one_low_goods_arrived` | `DOUBLE` | 单物料低峰到货 |
| `one_tall_goods_arrived` | `DOUBLE` | 单物料高峰到货 |
| `today_plan_shipment` | `DOUBLE` | 今日预计开货 |
| `recent_delivery_date` | `DOUBLE` | 最近一次开货的交货日期-dev |
| `recent_ship_num` | `DOUBLE` | 最近一次开货的交货数量 |
| `recent_delivery_date1` | `STRING` | 最近一次开货的交货日期 |
| `open_store_type` | `STRING` | 物料加入智能开货方式 |
| `days_since_inventory` | `STRING` | 最近盘点距开货日天数 |
| `days_since_opengoods` | `STRING` | 物料加入智能开货天数 |
| `recent_open_days` | `STRING` | 最近开货日距开货日天数 |
| `count_is_normal` | `STRING` | 物料最近盘点是否异常 |
| `dish_dd` | `STRING` | 新品已售天数 |
| `dish_new_online_dd` | `STRING` | 新品上线天数 |
| `is_new_type` | `STRING` | 新品类型：1有销售记录，2有对标品，3纯新品 |
| `future_onthewaynum` | `DOUBLE` | 未来在途 |
| `t_one_refer_order` | `DOUBLE` | 单物料T日参考订货 |
| `t1_one_refer_order` | `DOUBLE` | 单物料T+1日参考订货 |
| `t2_one_refer_order` | `DOUBLE` | 单物料T+2日参考订货 |
| `t3_one_refer_order` | `DOUBLE` | 单物料T+3日参考订货 |
| `t4_one_refer_order` | `DOUBLE` | 单物料T+4日参考订货 |
| `t5_one_refer_order` | `DOUBLE` | 单物料T+5日参考订货 |
| `t6_one_refer_order` | `DOUBLE` | 单物料T+6日参考订货 |
| `t7_one_refer_order` | `DOUBLE` | 单物料T+7日参考订货 |
| `t_set_refer_order` | `DOUBLE` | 物料集T日参考订货 |
| `t1_set_refer_order` | `DOUBLE` | 物料集T+1日参考订货 |
| `t2_set_refer_order` | `DOUBLE` | 物料集T+2日参考订货 |
| `t3_set_refer_order` | `DOUBLE` | 物料集T+3日参考订货 |
| `t4_set_refer_order` | `DOUBLE` | 物料集T+4日参考订货 |
| `t5_set_refer_order` | `DOUBLE` | 物料集T+5日参考订货 |
| `t6_set_refer_order` | `DOUBLE` | 物料集T+6日参考订货 |
| `t7_set_refer_order` | `DOUBLE` | 物料集T+7日参考订货 |
| `theory_stock` | `DOUBLE` | 计算日理论库存 |
| `onthewaynum` | `DOUBLE` | 非日配目标库存(基本单位) |
| `day_diff` | `STRING` | 非日配备货天数 |
| `base_recommend1` | `DOUBLE` | 推荐实际订货量 |
| `base_recommend_count` | `INT` | 推荐实际订货量使用次数 |
| `strategy_his_sales` | `STRING` | 策略昨日销量 |
| `wastage` | `STRING` | 是否小料台物料 |
| `yc_brand_code` | `STRING` | 品牌编码 |
| `yc_brand_name` | `STRING` | 品牌名称 |
| `wastage_type` | `STRING` | 消耗品路由 |
| `last14_arrived` | `STRING` | 过去14天到货 |
| `predict_order` | `DOUBLE` | 短保品预测订货量 |
| `t_minus1_expired_num` | `DOUBLE` | T-1过期量 |
| `t_expired_base_unit_num` | `DOUBLE` | T日过期量(基础单位) |
| `t1_expired_base_unit_num` | `DOUBLE` | T+1过期量(基础单位) |
| `t2_expired_base_unit_num` | `DOUBLE` | T+2过期量(基础单位) |
| `t3_expired_base_unit_num` | `DOUBLE` | T+3过期量(基础单位) |
| `t4_expired_base_unit_num` | `DOUBLE` | T+4过期量(基础单位) |
| `t5_expired_base_unit_num` | `DOUBLE` | T+5过期量(基础单位) |
| `t6_expired_base_unit_num` | `DOUBLE` | T+6过期量(基础单位) |
| `t7_expired_base_unit_num` | `DOUBLE` | T+7过期量(基础单位) |
| `is_over_short_shelf_life` | `STRING` | 是否超过短保阈值 |
| `cutoff_flag` | `STRING` | 早截单标识 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
