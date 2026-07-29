<!-- generated-from-code-field-index -->
# shop_name

## 定位结论

`shop_name` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。

## 关键代码入口

| 任务 | 声明表 |
|---|---|
| `knowledge/code/0605收货执行监控系统报表需求.sql` | `alg_prd_dev.ads_jxc_execute_monitor_df` |
| `knowledge/code/0713盘点大盘MARD数据推送.sql` | `alg_prd_dev.ads_ixc_scm_stock_large_market_hi` |
| `knowledge/code/0808开货频率逻辑更新.sql` | `alg_prd_dev.src_jxc_scm_open_new_cycle_configuration_df` |
| `knowledge/code/ads_chain_scm_collect_di.sql` | `alg_prd_dev.ads_chain_collect_di` |
| `knowledge/code/dwd_jxc_material_grading_wi_df.sql` | `argo_2.dwd_jxc_material_grading_wi_df` |
| `knowledge/code/孙文润_2023_02_13_14_02_46.sql` | `alg_prd_dev.dwd_algo_material_grading_wi` |
| `knowledge/code/智能投放分析1211.sql` | `alg_prd_dev.src_seal_stock_scm_inventory_hour_df` |
| `knowledge/code/算法推送店物料种类总数.sql` | `uat.ads_openstore_notin_orderfreq_test` |

## 排查边界

- 先从异常结果表确认字段值、对象键和分区。
- 再读取对应任务中该字段的最终赋值或透传表达式。
- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。
