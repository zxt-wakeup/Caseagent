<!-- generated-from-code-field-index -->
# company_id

## 定位结论

`company_id` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/菜品推荐测试表.sql` | `alg_prd.src_pos_pro_dish_list_detail_cptj_hi_test` |
| `knowledge/code/菜品推荐设计表.sql` | `pro_activity_config_detail` |
| `knowledge/code/菜品推荐设计表.sql` | `pro_hot_list_activity` |
| `knowledge/code/菜品推荐设计表.sql` | `pro_label_activity` |
| `knowledge/code/菜品推荐设计表.sql` | `pro_regular_activity` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
