# argo_2.ads_check_strategy_log_di

## 来源任务
- `knowledge/code/ads_check_strategy_log_di.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `entity_type` | `STRING` | 400001 |
| `entity_id` | `STRING` | data_id |
| `op_type` | `STRING` | 1 |
| `op_remark` | `STRING` | 算法计算核查 |
| `operator` | `STRING` | 算法系统推送 |
| `application_id` | `STRING` | 400 |
| `application_name` | `STRING` | 算法 |
| `op_time` | `STRING` | 操作时间 |
| `version` | `STRING` | 跑数版本 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 物料分类 |
| `route_categories` | `STRING` | 策略路由物料分类 |
| `currentdate` | `STRING` | 计算时间 |
| `status` | `STRING` | 状态码 |
| `order_type` | `STRING` | 订货方式 |
| `data_status` | `STRING` | 数据状态码 |
| `dish_list` | `STRING` | 菜品信息及预测 |
| `real_order_num` | `STRING` | 最终定货量 |
| `spec_proportion` | `STRING` | 开货规格 |
| `surplus_available_stock` | `STRING` | 计算时库存 |
| `trans_inventory_all` | `STRING` | 计算时在途库存 |
| `real_inventory` | `STRING` | 实时库存 |
| `trans_inventory_all_real` | `STRING` | 实时在途 |
| `change_amount_last1` | `STRING` | t-1日盘差 |
| `change_amount` | `STRING` | 今日盘差 |
| `real_calc_sell` | `STRING` | 今日实际出库 |
| `receive` | `STRING` | 今日领用 |
| `trans_inventory_today` | `STRING` | 今日在途 |
| `trans_inventory_tomorrow` | `STRING` | 今日已开 |
| `sell_num_low` | `STRING` | 低峰日均销量 |
| `sell_num_hight` | `STRING` | 高峰日均销量 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位 |
| `max_qty` | `STRING` | 近30天最大出库 |
| `open_num_low` | `STRING` | 低峰日均开货量 |
| `open_num_high` | `STRING` | 高峰日均开货量 |
| `one_low_goods_arrived` | `STRING` | 单物料低峰到货 |
| `one_tall_goods_arrived` | `STRING` | 单物料高峰到货 |
| `recent_ship_num` | `STRING` | 最近一次开货的交货数 |
| `recent_delivery_date1` | `STRING` | 最近一次开货的交货日期 |
| `safe_day` | `STRING` | 安全天数 |
| `param_std` | `STRING` | 标准差倍数 |
| `deliver_date` | `STRING` | 交货日期 |
| `final_date` | `STRING` | 实际可用日 |
| `recent_order_forbid_date_cnt` | `STRING` | 备货天数 |
| `onthewaynum` | `STRING` | 非日配目标库存(基本单位) |
| `day_diff` | `STRING` | 非日配备货天数 |
| `avg_hight_dailysales` | `STRING` | 平均高销 |
| `avg_low_dailysales` | `STRING` | 平均低销 |
| `date_type_list` | `STRING` | 日期类型 |
| `leading_time` | `STRING` | 备货周期 |
| `max_target_inventory` | `STRING` | 最大目标库存 |
| `min_target_inventory` | `STRING` | 最小目标库存 |
| `fc_inv_target_inventory` | `STRING` | 目标库存 |
| `is_weekend` | `STRING` | 日期性质 |
| `divides` | `STRING` | ABC品 |
| `fc_inv_param_std` | `STRING` | 标准差 |
| `dish_status` | `STRING` | 菜品状态 |
| `next_order_date` | `STRING` | 下一订单日 |
| `tgt_inv_recent_order_forbid_date_cnt` | `STRING` | 最近订单日期 |
| `order_forbid_date_list` | `STRING` | 禁止开货日期列表 |
| `fc_inv_beginning_inventory` | `STRING` | 期初库存 |
| `log_real_inventory` | `STRING` | 真实库存 |
| `residue` | `STRING` | 剩余库存 |
| `fc_inv_trans_inventory_all` | `STRING` | 在途库存 |
| `trans_inventory` | `STRING` | 在途库存明细 |
| `expiration_date` | `STRING` | 截止日期 |
| `fc_inv_real_calc_sell` | `STRING` | 今日已出库 |
| `target_inventory` | `STRING` | 目标库存 |
| `deduct_beginning_inventory` | `STRING` | 期初库存 |
| `category_name` | `STRING` | 品类名称 |
| `deduct_parent_category_name` | `STRING` | 父类名称 |
| `safe_inventory` | `STRING` | 安全库存 |
| `deduct_last` | `STRING` | 原始扣减 |
| `deduct` | `STRING` | 最终扣减 |
| `unit_no` | `STRING` | 原始规格 |
| `order_unit_code` | `STRING` | 推荐规格 |
| `order_result_with_spec` | `STRING` | 规格数量 |
| `order_result_with_begin_after` | `STRING` | 获取期初库存 |
| `transfer_dic` | `STRING` | 单位详情 |
| `source_code` | `STRING` | 规格编码 |
| `business_type` | `STRING` | 业务类型 |
| `old_recommend_num` | `STRING` | 最近订单日期 |
| `recommend_num_with_tran` | `STRING` | 推荐量 |
| `new_recommend_num` | `STRING` | 修正订货数 |
| `new_beginning_inventory` | `STRING` | 转换目标库存 |
| `method_reson` | `STRING` | 修正类型 |
| `hood_flag` | `STRING` | 标识 |
| `hood_max_qty` | `STRING` | 30天最高销量 |
| `max_qty_in` | `STRING` | 30天日配最大开货量 |
| `open_num_today` | `STRING` | 昨日销量 |
| `today_out` | `STRING` | T日参考销量 |
| `tommorrow_out` | `STRING` | T+1日参考销量 |
| `sell_num_avg_today` | `STRING` | T日高低峰参考均销量 |
| `sell_num_avg_tomorrow` | `STRING` | T+1日高低峰参考均销量 |
| `sell_num_avg_after_tomorrow` | `STRING` | T+2日高低峰参考均销量 |
| `sell_num_avg_yesterday` | `STRING` | T-1日高低峰参考均销量 |
| `min_cot` | `STRING` | 海豹配置系数min_cot |
| `max_cot` | `STRING` | 海豹配置系数max_cot |
| `data_flag` | `STRING` | 销售日类型 |
| `calc_date_sale_log` | `STRING` | 未来销售预测 |
| `hood_order_type` | `STRING` | 订货方式 |
| `new_hood_type_low_apply` | `STRING` | 采纳类型 |
| `order_real_rate` | `STRING` | 偏好比例 |
| `order_date_real_order` | `STRING` | 偏好下单数 |
| `order_real_json` | `STRING` | 近2周下单习惯 |
| `inventory_y` | `STRING` | 库存是否可信 |
| `log_content` | `STRING` | 日志内容 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
