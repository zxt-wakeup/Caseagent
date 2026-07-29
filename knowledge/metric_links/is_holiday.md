<!-- generated-from-code-field-index -->
# is_holiday

## 定位结论

`is_holiday` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/样本表建表.sql` | `argo_2_dev.dws_dish_seq2seq_train_sample_di` |
| `knowledge/code/特征构建建表语句.sql` | `alg_prd.dwd_forecast_material_classify_features_di_v1` |
| `knowledge/code/王晓阳_2026_06_16_20_18_53.sql` | `argo_2_dev.dws_dish_seq2seq_train_sample_di` |
| `knowledge/code/节假日优化预测0409.sql` | `alg_prd.dim_date_ya_new` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
