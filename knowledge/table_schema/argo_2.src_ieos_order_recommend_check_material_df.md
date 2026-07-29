# argo_2.src_ieos_order_recommend_check_material_df

## 来源任务
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/src_ieos_order_recommend_check_material_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增ID |
| `data_id` | `STRING` | 唯一主键 |
| `check_id` | `BIGINT` | 核查ID |
| `version` | `STRING` | 版本号 |
| `city_name` | `STRING` | 城市 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `brand_code` | `STRING` | 品牌编码 |
| `brand_name` | `STRING` | 品牌名称 |
| `parent_category_name` | `STRING` | 一级分类 |
| `parent_category_id` | `STRING` | 一级分类编码 |
| `category_name` | `STRING` | 二级分类 |
| `category_id` | `STRING` | 二级分类编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `recommendnum` | `DECIMAL(38,18)` | T日推荐开货数量 |
| `change_amount` | `DECIMAL(38,18)` | 累计盘差（近两次盘差的和） |
| `change_amount_last1` | `DECIMAL(38,18)` | 今日盘差（最近一次的盘差） |
| `open_num_low` | `DECIMAL(38,18)` | 低峰日均开货量 |
| `open_num_high` | `DECIMAL(38,18)` | 高峰日均开货量 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位 |
| `surplus_available_stock` | `DECIMAL(38,18)` | 计算时库存 |
| `business_type` | `STRING` | 是否直送 |
| `divides` | `STRING` | ABC品 |
| `safe_day` | `BIGINT` | 安全天数 |
| `reduce_last1` | `DECIMAL(38,18)` | T-1出库 |
| `sell_num` | `DECIMAL(38,18)` | T&T+1理论出库数量 |
| `trans_inventory_all` | `DECIMAL(38,18)` | 在途库存 |
| `sell_num_low` | `DECIMAL(38,18)` | 低峰销量 |
| `sell_num_hight` | `DECIMAL(38,18)` | 高峰销量 |
| `status` | `BIGINT` | 数据状态 |
| `real_calc_sell` | `DECIMAL(38,18)` | 今日实际出库 |
| `forecast` | `STRING` | 预测值 |
| `recommendnum1` | `DECIMAL(38,18)` | 推荐数量 |
| `recommendunit` | `STRING` | 推荐单位 |
| `max_qty` | `DECIMAL(38,18)` | 近30天最大日出库 |
| `shop_id` | `STRING` |  |
| `source_code` | `STRING` |  |
| `real_inventory` | `DECIMAL(38,18)` | 真实库存 |
| `receive` | `DECIMAL(38,18)` | 今日领用 |
| `trans_inventory_all_real` | `DECIMAL(38,18)` | 实时在途 |
| `trans_inventory_today` | `DECIMAL(38,18)` | 今日在途 |
| `trans_inventory_tomorrow` | `DECIMAL(38,18)` | 今日开货 |
| `material_replace_code` | `STRING` | 物料替换关系 |
| `is_short_sku` | `DECIMAL(38,18)` | 是否短保品 |
| `expiration_date` | `DECIMAL(38,18)` | 保质期 |
| `max_inventory_date` | `STRING` | 最近盘点日 |
| `inventory_level` | `DECIMAL(38,18)` | 库存水位线 |
| `order_type` | `STRING` | 订货方式 |
| `hood_sign` | `STRING` | 是否兜底策略 |
| `deliver_date` | `STRING` | 预计交货日期 |
| `sell_num_avg_today` | `DECIMAL(38,18)` | T日高低峰参考均销量 |
| `sell_num_avg_tomorrow` | `DECIMAL(38,18)` | T+1日高低峰参考均销量 |
| `sell_num_avg_after_tomorrow` | `DECIMAL(38,18)` | T+2日高低峰参考均销量 |
| `sell_num_avg_yesterday` | `DECIMAL(38,18)` | T-1日高低峰参考均销量 |
| `sell_num_avg_begin_inventory` | `DECIMAL(38,18)` | 销售日期初量(销量用均值) |
| `trans_sell_num_avg` | `DECIMAL(38,18)` | 在途周期消耗量 |
| `spec_proportion` | `DECIMAL(38,18)` | 开货规格 |
| `min_target_inventory` | `DECIMAL(38,18)` | 最小目标库存 |
| `max_target_inventory` | `DECIMAL(38,18)` | 最大目标库存 |
| `is_thaw_time` | `STRING` | 是否解冻品 |
| `forecast_today` | `DECIMAL(38,18)` | 今日预测 |
| `forecast_tomorrow` | `DECIMAL(38,18)` | 明日预测 |
| `forecast_after_tomorrow` | `DECIMAL(38,18)` | 后日预测 |
| `rule_value` | `STRING` | 核查规则 |
| `next_order_date` | `STRING` | 非日配门店下个订货日 |
| `is_order_day` | `STRING` | 今日是否开货 |
| `sales_days` | `BIGINT` | 售卖天数 |
| `recommendunitcode` | `STRING` | 推荐单位编码 |
| `data_status` | `STRING` |  |
| `replace_material_status` | `STRING` | 正常，异常，该物料未配置替换物料集 |
| `area` | `STRING` | 仓信息 |
| `is_distribute` | `STRING` | 数据是否下发核查表 |
| `if_manual_buffer` | `STRING` | 预测干预情况 |
| `forecast_today4` | `DECIMAL(38,18)` | 订货日第4天预测 |
| `forecast_today5` | `DECIMAL(38,18)` | 订货日第5天预测 |
| `forecast_today6` | `DECIMAL(38,18)` | 订货日第6天预测 |
| `forecast_today7` | `DECIMAL(38,18)` | 订货日第7天预测 |
| `forecast_yesterday` | `DECIMAL(38,18)` | 订货日昨天预测（昨天为销售日时出的预测） |
| `foc_rate` | `DECIMAL(38,18)` | 未来销量波动情况 |
| `hood_order_type` | `STRING` | 短保品订货标识 |
| `min_quantity` | `DECIMAL(38,18)` | 最小起订量 |
| `ds_check` | `STRING` |  |
| `final_date` | `STRING` | 实际可用日期 |
| `limit_quantity_day` | `DECIMAL(38,18)` | 每天限购数量 |
| `limit_quantity_end_date` | `TIMESTAMP` | 限购失效日期 |
| `one_low_goods_arrived` | `DECIMAL(38,18)` | 单物料低峰到货 |
| `one_tall_goods_arrived` | `DECIMAL(38,18)` | 单物料高峰到货 |
| `today_plan_shipment` | `DECIMAL(38,18)` | 今日预计开货 |
| `recent_ship_num` | `DECIMAL(38,18)` | 最近一次开货的交货数 |
| `open_store_type` | `STRING` | 物料加入智能开货方式 |
| `days_since_inventory` | `BIGINT` | 最近盘点距开货日天数 |
| `days_since_opengoods` | `BIGINT` | 物料加入智能开货天数 |
| `recent_open_days` | `BIGINT` | 最近开货日距开货日天数 |
| `count_is_normal` | `STRING` | 物料最近盘点是否异常 |
| `dish_dd` | `BIGINT` | 新品已售天数 |
| `dish_new_online_dd` | `STRING` | 新品上线天数 |
| `is_new_type` | `BIGINT` | 新品类型：1有销售记录，2有对标品，3纯新品 |
| `future_onthewaynum` | `DECIMAL(38,18)` | 未来在途 |
| `t_one_refer_order` | `DECIMAL(38,18)` | 单物料T日参考订货 |
| `t1_one_refer_order` | `DECIMAL(38,18)` | 单物料T+1日参考订货 |
| `t2_one_refer_order` | `DECIMAL(38,18)` | 单物料T+2日参考订货 |
| `t3_one_refer_order` | `DECIMAL(38,18)` | 单物料T+3日参考订货 |
| `t4_one_refer_order` | `DECIMAL(38,18)` | 单物料T+4日参考订货 |
| `t5_one_refer_order` | `DECIMAL(38,18)` | 单物料T+5日参考订货 |
| `t6_one_refer_order` | `DECIMAL(38,18)` | 单物料T+6日参考订货 |
| `t7_one_refer_order` | `DECIMAL(38,18)` | 单物料T+7日参考订货 |
| `t_set_refer_order` | `DECIMAL(38,18)` | 物料集T日参考订货 |
| `t1_set_refer_order` | `DECIMAL(38,18)` | 物料集T+1日参考订货 |
| `t2_set_refer_order` | `DECIMAL(38,18)` | 物料集T+2日参考订货 |
| `t3_set_refer_order` | `DECIMAL(38,18)` | 物料集T+3日参考订货 |
| `t4_set_refer_order` | `DECIMAL(38,18)` | 物料集T+4日参考订货 |
| `t5_set_refer_order` | `DECIMAL(38,18)` | 物料集T+5日参考订货 |
| `t6_set_refer_order` | `DECIMAL(38,18)` | 物料集T+6日参考订货 |
| `t7_set_refer_order` | `DECIMAL(38,18)` | 物料集T+7日参考订货 |
| `recent_delivery_date1` | `STRING` | 最近一次开货的交货日期 |
| `theory_stock` | `DECIMAL(38,18)` | 计算日理论库存 |
| `onthewaynum` | `DECIMAL(38,18)` |  非日配目标库存(基本单位) |
| `day_diff` | `BIGINT` | 非日配备货天数(实际) |
| `rule_value_init` | `STRING` | 核查规则_初始 |
| `rule_value_operator` | `STRING` | 核查规则_运营操作 |
| `spec_num` | `DECIMAL(38,18)` | 规格系数 |
| `whole_spec` | `DECIMAL(38,18)` | 整规格 |
| `reference_sales_num` | `DECIMAL(38,18)` | 参考销量 |
| `on_the_way_sales_num` | `DECIMAL(38,18)` | 在途销量 |
| `single_material_reference_sales_num` | `DECIMAL(38,18)` | 单物料参考销量 |
| `material_collection_reference_open_goods_num` | `DECIMAL(38,18)` | 物料集参考开货 |
| `calc_date_sale_log` | `STRING` | 订货日未来7天参考日均销量 |
| `base_recommend1` | `DECIMAL(38,18)` | 建议实际开货量 |
| `base_recommend_count` | `BIGINT` | 建议实际开货量使用次数 |
| `strategy_his_sales` | `STRING` | 策略昨日销量字段 |
| `wastage` | `STRING` | 是否消耗品 是，否 |
| `wastage_type` | `STRING` | 消耗品路由 |
| `last14_arrived` | `STRING` | 过去14天到货 |
| `predict_order` | `DECIMAL(38,18)` | 预测下单量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
