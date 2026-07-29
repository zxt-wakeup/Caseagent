<!-- generated-from-code-field-index -->
# pos_store_id

## 定位结论

`pos_store_id` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/ads_algo_notin_freq_in_yyconf_df.sql` | `argo_2.ads_algo_notin_freq_in_yyconf_df` |
| `knowledge/code/case2.sql` | `argo_2_dev.lj_test_package_gy_test` |
| `knowledge/code/dwd_algo_new_material_sale_trend_df.sql` | `argo_2.dwd_algo_new_material_sale_trend_df` |
| `knowledge/code/dwd_dish_data_aggregate_df.sql` | `argo_2.dwd_dish_data_aggregate_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_dish_new_final_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_forecast_dish_sale_model_df` |
| `knowledge/code/dwd_forecast_dish_package_new_df.sql` | `argo_2.dwd_forecast_dish_package_new_df` |
| `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql` | `argo_2.dwd_forecast_dish_sale_pocket_basedata_df` |
| `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql` | `argo_2.dwd_forecast_dish_sale_ratio_basedata_df` |
| `knowledge/code/dwd_jxc_cutoff_material_deal_df.sql` | `argo_2.dwd_jxc_cutoff_material_deal_df` |
| `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql` | `argo_2_dev.dwd_jxc_dish_sales_deviation_analysis_df` |
| `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql` | `argo_2.ads_jxc_inventory_sales_warning_v2_df` |
| `knowledge/code/dwd_jxc_material_grading_wi_df.sql` | `argo_2.dwd_jxc_material_grading_wi_df` |
| `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql` | `argo_2.dwd_jxc_sale_stock_change_base_hf` |
| `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql` | `argo_2.dwd_jxc_scm_store_material_order_freq_hf` |
| `knowledge/code/dwd_stock_goods_inventory_snapshot_di.sql` | `argo_2.dwd_stock_goods_inventory_snapshot_di` |
| `knowledge/code/口味数据销量取数.sql` | `alg_prd_dev.ads_pot_dish_sale_dev1110` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_di` |
| `knowledge/code/算法推送店物料种类总数.sql` | `uat.ads_openstore_notin_orderfreq_test` |
| `knowledge/code/门店盘点模型表_自研模型.sql` | `alg_prd.dwd_inventory_store_di` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
