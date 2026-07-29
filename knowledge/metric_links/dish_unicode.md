<!-- generated-from-code-field-index -->
# dish_unicode

## 定位结论

`dish_unicode` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/0830点击率预测.sql` | `alg_prd.dwd_forecast_dish_table_ratio_model_di` |
| `knowledge/code/ads_forecast_dish_sale_pro_dis_di.sql` | `alg_prd.ads_forecast_dish_sale_pro_dis_di` |
| `knowledge/code/case2.sql` | `argo_2_dev.lj_test_package_gy_test` |
| `knowledge/code/dwd_dish_new_df.sql` | `uat.ads_dish_unicode_new_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_dish_new_final_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_forecast_dish_sale_model_df` |
| `knowledge/code/dwd_forecast_dish_package_new_df.sql` | `argo_2.dwd_forecast_dish_package_new_df` |
| `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql` | `argo_2.dwd_forecast_dish_sale_pocket_basedata_df` |
| `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql` | `argo_2.dwd_forecast_dish_sale_ratio_basedata_df` |
| `knowledge/code/sql_test1.sql` | `argo_2_dev.ads_argo_position_shift_dish_detail_df` |
| `knowledge/code/sql_test1.sql` | `argo_2_dev.ads_argo_position_shift_dish_hour_df` |
| `knowledge/code/外卖预测数据探索.sql` | `alg_prd.dwd_store_tk_dish_qty_log_df` |
| `knowledge/code/小时销量事实表.sql` | `argo_2_dev.dwd_jxc_dish_hour_sales_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate_di` |
| `knowledge/code/样本表建表.sql` | `argo_2_dev.dws_dish_seq2seq_train_sample_di` |
| `knowledge/code/沽清2.sql` | `argo_2_dev.ads_beef_gq_df2` |
| `knowledge/code/点菜明细.sql` | `alg_prd_dev.src_feishu_taste_dish_df` |
| `knowledge/code/王晓阳_2026_06_16_20_18_53.sql` | `argo_2_dev.dws_dish_seq2seq_train_sample_di` |
| `knowledge/code/笔记.sql` | `alg_prd_dev.ods_new_dish_add_df` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
