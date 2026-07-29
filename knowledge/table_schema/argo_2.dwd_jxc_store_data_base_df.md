# argo_2.dwd_jxc_store_data_base_df

## 来源任务
- `knowledge/code/de_qbi_argo_store_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_data_base_df.sql`
- `knowledge/code/dwd_temp_dev2pro_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `prov_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `pos_store_id` | `STRING` | POS门店ID |
| `customer_code` | `STRING` | 客户编码 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `mid_store_flag` | `BIGINT` | 是否中台开货门店 |
| `store_status_name` | `STRING` | 门店营业状态 |
| `pay_quantity` | `DOUBLE` | 销售量 |
| `pay_money` | `DOUBLE` | 销售额 |
| `gross_profit_money` | `DOUBLE` | 毛利 |
| `task_sale_money` | `DOUBLE` | 动促优惠额 |
| `borrow_money` | `DOUBLE` | 借货金额 |
| `borrow_cnt` | `BIGINT` | 借货次数 |
| `expire_money` | `DOUBLE` | 过期金额 |
| `return_money` | `DOUBLE` | 退货金额 |
| `begin_available_stock` | `DOUBLE` | 开门库存 |
| `begin_available_stock_money` | `DOUBLE` | 开门库存金额 |
| `sales_amount` | `DOUBLE` | 销售出库量 |
| `sales_money` | `DOUBLE` | 销售出库金额 |
| `dish_sellout_numerator` | `DOUBLE` | 菜品沽清分子 |
| `dish_sellout_denominator` | `DOUBLE` | 菜品沽清分母 |
| `dish_sellout_rate` | `DOUBLE` | 菜品沽清率 |
| `material_group_sellout_numerator` | `DOUBLE` | 物料缺货分子 |
| `material_group_sellout_denominator` | `DOUBLE` | 物料缺货分母 |
| `material_sellout_rate` | `DOUBLE` | 物料缺货率 |
| `turnover` | `DOUBLE` | 周转-开门库存量/销售量 |
| `turnover_money` | `DOUBLE` | 周转-开门库存金额/销售金额 |
| `return_rate` | `DOUBLE` | 退货率 |
| `task_sale_rate` | `DOUBLE` | 动促优惠率 |
| `cover_numerator` | `DOUBLE` | 智能开货物料覆盖分子 |
| `cover_denominator` | `DOUBLE` | 智能开货物料覆盖分母 |
| `cover_rate` | `DOUBLE` | 智能开货物料覆盖率 |
| `acceptance_numerator` | `DOUBLE` | 智能开货采纳分子 |
| `acceptance_denominator` | `DOUBLE` | 智能开货采纳分母 |
| `acceptance_rate` | `DOUBLE` | 智能开货采纳率 |
| `automation_numerator` | `DOUBLE` | 自动化率分子 |
| `automation_denominator` | `DOUBLE` | 自动化率分母 |
| `automation_rate` | `DOUBLE` | 自动化率 |
| `forecast_denominator` | `DOUBLE` | 预测分母 |
| `t1_forecast_numerator` | `DOUBLE` | T1预测偏差分子 |
| `t1_forecast_acc` | `DOUBLE` | T1预测准确率 |
| `t2_forecast_numerator` | `DOUBLE` | T2预测偏差分子 |
| `t2_forecast_acc` | `DOUBLE` | T2预测准确率 |
| `inventory_deviation_numerator` | `DOUBLE` | 盘点偏差分子 |
| `inventory_deviation_denominator` | `DOUBLE` | 盘点偏差分母 |
| `inventory_acc_rate` | `DOUBLE` | 盘点准确率 |
| `low_zql_numerator` | `DOUBLE` | 盘点低准确率分子 |
| `low_zql_denominator` | `DOUBLE` | 盘点低准确率分母 |
| `low_zql_rate` | `DOUBLE` | 盘点低准确率占比 |
| `plan_delivery_qty` | `DOUBLE` | 计划到货量 |
| `actual_delivery_qty` | `DOUBLE` | 实际到货量 |
| `delivery_fulfillment_rate` | `DOUBLE` | 到货满足率 |
| `biz_date` | `STRING` | 业务日期 |
| `expire_amount` | `DOUBLE` | 过期物料数量 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
