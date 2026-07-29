<!-- generated-from-code-field-index -->
# dish_code

## 定位结论

`dish_code` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/ads_algo_notin_freq_in_yyconf_df.sql` | `argo_2.ads_algo_notin_freq_in_yyconf_df` |
| `knowledge/code/dwd_dish_new_df.sql` | `uat.ads_dish_unicode_new_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_dish_new_final_df` |
| `knowledge/code/dwd_forecast_dish_package_new_df.sql` | `argo_2.dwd_forecast_dish_package_new_df` |
| `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql` | `argo_2_dev.dwd_jxc_dish_sales_deviation_analysis_df` |
| `knowledge/code/外卖预测数据探索.sql` | `alg_prd.dwd_store_tk_dish_qty_log_df` |
| `knowledge/code/小时销量事实表.sql` | `argo_2_dev.dwd_jxc_dish_hour_sales_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate2_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate3_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate_mi` |
| `knowledge/code/智能开货门店菜品明细.sql` | `dish_code_0306` |
| `knowledge/code/样本表建表.sql` | `argo_2_dev.dws_dish_seq2seq_train_sample_di` |
| `knowledge/code/沽清2.sql` | `argo_2_dev.ads_beef_gq_df2` |
| `knowledge/code/点菜明细.sql` | `alg_prd_dev.src_feishu_taste_dish_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
