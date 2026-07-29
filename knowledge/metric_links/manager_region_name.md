<!-- generated-from-code-field-index -->
# manager_region_name

## 定位结论

`manager_region_name` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/0605收货执行监控系统报表需求.sql` | `alg_prd_dev.ads_jxc_execute_monitor_df` |
| `knowledge/code/酒水盘点上嗨嗨建表.sql` | `alg_prd_dev.ads_trd_material_inventory_detail_tohihi_di` |
| `knowledge/code/门店盘点模型表_自研模型.sql` | `alg_prd.dwd_inventory_store_di` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
