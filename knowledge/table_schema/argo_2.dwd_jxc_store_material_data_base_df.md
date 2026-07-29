# argo_2.dwd_jxc_store_material_data_base_df

## 来源任务
- `knowledge/code/dwd_jxc_store_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_agg_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `sku_code` | `STRING` | SKU编码 |
| `material_group_id` | `STRING` | 替换物料集 |
| `replace_material_names` | `STRING` | 替换物料名称集合 |
| `replace_materials` | `STRING` | 替换物料编码集合 |
| `parent_category_name` | `STRING` | 一级名称 |
| `category_name` | `STRING` | 二级名称 |
| `wastage_material_flag` | `BIGINT` | 消耗品标识 |
| `storage_mode_label` | `STRING` | 温层 |
| `material_base_unit_name` | `STRING` | 物料基础单位名称 |
| `material_unit_name` | `STRING` | 单位名称 |
| `area` | `STRING` | 大仓 |
| `customer_code` | `STRING` | 客户编码 |
| `pos_store_id` | `STRING` | POS门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `bp_days` | `BIGINT` | 订货周期 |
| `leading_time` | `BIGINT` | 到货周期 |
| `sales_amount` | `DOUBLE` | 销售出库数量 |
| `sales_money` | `DOUBLE` | 销售出库金额 |
| `begin_available_stock` | `DOUBLE` | 期初可用库存 |
| `begin_available_stock_money` | `DOUBLE` | 期初可用库存金额 |
| `receive_amount` | `DOUBLE` | 到货数量 |
| `receive_money` | `DOUBLE` | 到货金额 |
| `return_amount` | `DOUBLE` | 退货数量 |
| `return_money` | `DOUBLE` | 退货金额 |
| `sellout_numerator` | `BIGINT` | 缺货分子 |
| `sellout_denominator` | `BIGINT` | 缺货分母 |
| `sellout_rate` | `BIGINT` | 缺货率 |
| `sellout_dish` | `STRING` | 缺货菜品 |
| `sellout_hours` | `STRING` | 缺货小时 |
| `replace_sellout_numerator` | `BIGINT` | 替换物料缺货分子 |
| `replace_sellout_denominator` | `BIGINT` | 替换物料缺货分母 |
| `replace_sellout_rate` | `BIGINT` | 替换物料缺货率 |
| `turnover` | `STRING` | 周转天数 |
| `actual_delivery_qty` | `DOUBLE` | 实际到货数量 |
| `plan_delivery_qty` | `DOUBLE` | 计划到货数量 |
| `cover_numerator` | `BIGINT` | 物料覆盖分子 |
| `cover_denominator` | `BIGINT` | 物料覆盖分母 |
| `cover_rate` | `BIGINT` | 物料覆盖率 |
| `algo_acceptance_numerator` | `BIGINT` | 推荐开货采纳分子 |
| `algo_acceptance_denominator` | `BIGINT` | 推荐开货采纳分母 |
| `algo_acceptance_rate` | `BIGINT` | 推荐开货采纳率 |
| `automation_numerator` | `BIGINT` | 自动化率分子 |
| `automation_denominator` | `BIGINT` | 自动化率分母 |
| `automation_rate` | `BIGINT` | 自动化率 |
| `forecast_t1` | `DOUBLE` | T-1预测量 |
| `t1_forecast_bias` | `DOUBLE` | T-1预测偏差 |
| `forecast_t2` | `DOUBLE` | T-2预测量 |
| `t2_forecast_bias` | `DOUBLE` | T-2预测偏差 |
| `order_date_recommend_base_unit` | `DOUBLE` | T-2算法开货量-基础单位 |
| `order_date_recommend_unit` | `DOUBLE` | T-2算法开货量-订货单位 |
| `order_date_real_order_base_unit` | `DOUBLE` | T-2实际开货量-基础单位 |
| `order_date_real_order_unit` | `DOUBLE` | T-2实际开货量-订货单位 |
| `last_order_date` | `STRING` | 上次订货日期 |
| `adjust_price` | `DOUBLE` | 订货成本价-订货单位 |
| `unit_price` | `DOUBLE` | 订货成本价-基础单位 |
| `material_unit_molecule` | `DOUBLE` | 单位换算分子 |
| `material_unit_denominator` | `DOUBLE` | 单位换算分母 |
| `prov_name` | `STRING` | 省份名称 |
| `city_name` | `STRING` | 城市名称 |
| `mid_store_flag` | `BIGINT` | 中台门店 |
| `is_sale_dish` | `BIGINT` | 是否对应在售菜品 |
| `expire_amount` | `DOUBLE` | 过期数量 |
| `expire_money` | `DOUBLE` | 过期费用 |
| `borrow_amount` | `DOUBLE` | 借货数量 |
| `borrow_money` | `DOUBLE` | 借货费用 |
| `ds` | `STRING` | 业务日期yyyymmdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期yyyymmdd |
