<!-- generated-from-code-field-index -->
# order_cnt

## 定位结论

`order_cnt` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/小时销量事实表.sql` | `argo_2_dev.dwd_jxc_dish_hour_sales_di` |
| `knowledge/code/自动开货预测部分.sql` | `alg_prd.algo_smartorder_order_task_hi` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
