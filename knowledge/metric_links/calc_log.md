<!-- generated-from-code-field-index -->
# calc_log

## 定位结论

`calc_log` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/0830点击率预测.sql` | `alg_prd.dwd_forecast_dish_table_ratio_model_di` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_dish_new_final_df` |
| `knowledge/code/dwd_dish_new_final_df.sql` | `argo_2.dwd_forecast_dish_sale_model_df` |
| `knowledge/code/外卖预测数据探索.sql` | `alg_prd.dwd_store_tk_dish_qty_log_df` |
| `knowledge/code/菜品分类表结构修改.sql` | `alg_prd_dev.dwd_forecast_dish_calss_model_di` |
| `knowledge/code/菜品分类表结构修改.sql` | `alg_prd_dev.dws_forecast_dish_calss_result_di` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
