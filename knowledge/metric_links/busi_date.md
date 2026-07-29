<!-- generated-from-code-field-index -->
# busi_date

## 定位结论

`busi_date` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/各分类策略下周转售罄指标情况占比.sql` | `uat.liujie_002` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate2_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate3_di` |
| `knowledge/code/建表.sql` | `alg_prd.ads_dish_material_gross_profit_rate_di` |
| `knowledge/code/特征构建建表语句.sql` | `alg_prd.dwd_forecast_material_classify_features_di_v1` |
| `knowledge/code/门店销售额.sql` | `argo_2_dev.task_sale_money0610` |
| `knowledge/code/门店销售额.sql` | `argo_2_dev.task_sale_money0615` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
