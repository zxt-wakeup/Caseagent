# argo_2.dwd_jxc_store_material_agg_data_base_df

## 来源任务
- `knowledge/code/de_qbi_argo_store_material_agg_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_agg_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `customer_code` | `STRING` | 客户编码 |
| `pos_store_id` | `STRING` | POS门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `prov_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `area` | `STRING` | 大仓 |
| `mid_store_flag` | `BIGINT` | 中台门店标识 |
| `parent_category_name` | `STRING` | 一级名称 |
| `storage_mode_label` | `STRING` | 温层 |
| `wastage_material_flag` | `BIGINT` | 消耗品标识 |
| `material_cnt` | `BIGINT` | 物料数 |
| `sales_amount` | `DOUBLE` | 销售出库数量 |
| `sales_money` | `DOUBLE` | 销售出库金额 |
| `begin_available_stock` | `DOUBLE` | 期初可用库存 |
| `begin_available_stock_money` | `DOUBLE` | 期初可用库存金额 |
| `receive_amount` | `DOUBLE` | 到货数量 |
| `receive_money` | `DOUBLE` | 到货金额 |
| `return_amount` | `DOUBLE` | 退货数量 |
| `return_money` | `DOUBLE` | 退货金额 |
| `expire_amount` | `DOUBLE` | 过期数量 |
| `expire_money` | `DOUBLE` | 过期金额 |
| `borrow_amount` | `DOUBLE` | 借货数量 |
| `borrow_money` | `DOUBLE` | 借货金额 |
| `sellout_numerator` | `DOUBLE` | 缺货分子 |
| `sellout_denominator` | `DOUBLE` | 缺货分母 |
| `sellout_rate` | `DOUBLE` | 缺货率 |
| `turnover` | `DOUBLE` | 周转天数 |
| `actual_delivery_qty` | `DOUBLE` | 实际到货数量 |
| `plan_delivery_qty` | `DOUBLE` | 计划到货数量 |
| `cover_numerator` | `DOUBLE` | 物料覆盖分子 |
| `cover_denominator` | `DOUBLE` | 物料覆盖分母 |
| `cover_rate` | `DOUBLE` | 物料覆盖率 |
| `algo_acceptance_numerator` | `DOUBLE` | 推荐开货采纳分子 |
| `algo_acceptance_denominator` | `DOUBLE` | 推荐开货采纳分母 |
| `algo_acceptance_rate` | `DOUBLE` | 推荐开货采纳率 |
| `automation_numerator` | `DOUBLE` | 自动化率分子 |
| `automation_denominator` | `DOUBLE` | 自动化率分母 |
| `automation_rate` | `DOUBLE` | 自动化率 |
| `forecast_t1` | `DOUBLE` | T-1预测量 |
| `t1_forecast_bias` | `DOUBLE` | T-1预测偏差 |
| `forecast_t2` | `DOUBLE` | T-2预测量 |
| `t2_forecast_bias` | `DOUBLE` | T-2预测偏差 |
| `order_date_recommend_base_unit` | `DOUBLE` | T-2算法开货量-基础单位 |
| `order_date_recommend_unit` | `DOUBLE` | T-2算法开货量-订货单位 |
| `order_date_real_order_base_unit` | `DOUBLE` | T-2实际开货量-基础单位 |
| `order_date_real_order_unit` | `DOUBLE` | T-2实际开货量-订货单位 |
| `biz_date` | `STRING` | 业务日期yyyymmdd |
| `ds` | `STRING` | 业务日期yyyymmdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期yyyymmdd |
