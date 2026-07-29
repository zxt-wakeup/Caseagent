<!-- generated-from-code-field-index -->
# txzt_text

## 定位结论

`txzt_text` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/0724物料白名单.sql` | `alg_prd.src_jxc_inventory_whitelist_df` |
| `knowledge/code/0724物料白名单.sql` | `alg_prd_dev.src_jxc_inventory_whitelist_df` |
| `knowledge/code/测试__2.sql` | `alg_prd.src_feishu_dish_bom_not_df` |
| `knowledge/code/测试__2.sql` | `alg_prd_dev.src_feishu_dish_bom_not_df` |
| `knowledge/code/稽查.sql` | `alg_prd.src_feishu_material_check_di` |
| `knowledge/code/稽查.sql` | `alg_prd_dev.src_feishu_material_check_di` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
