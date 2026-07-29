<!-- generated-from-code-field-index -->
# dish_type_parent_code

## 定位结论

`dish_type_parent_code` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df` |
| `knowledge/code/王晓阳_2026_06_01_16_05_51.sql` | `alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df` |
| `knowledge/code/菜品推荐建表.sql` | `alg_prd.ods_dish_recommend_constant_label_di` |
| `knowledge/code/菜品推荐建表.sql` | `alg_prd.ods_dish_recommend_hot_list_di` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
