<!-- generated-from-code-field-index -->
# qty

## 定位结论

`qty` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/增加样本数_前一年同时期前后八周数据.sql` | `alg_prd_dev.dwd_forecast_dish_calssify_features_di` |
| `knowledge/code/外卖预测数据探索.sql` | `alg_prd.dwd_store_tk_dish_qty_log_df` |
| `knowledge/code/孙文润_2022_11_29_11_08_25.sql` | `alg_prd.dwd_forecast_table_basedata_lgbm_di_test` |
| `knowledge/code/寒暑假操作步骤.sql` | `alg_prd_dev.dwd_forecast_table_basedata_lgbm_di_0726` |
| `knowledge/code/未填报飞书疫情但营业数据异常.sql` | `alg_prd_dev.dwd_forecast_dish_calssify_features_di` |
| `knowledge/code/特征构建建表语句.sql` | `alg_prd.dwd_forecast_material_classify_features_di_v1` |
| `knowledge/code/疫情填报特征添加.sql` | `alg_prd_dev.dwd_forecast_dish_calssify_features_di_yq` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
