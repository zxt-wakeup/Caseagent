# strategy_his_sales

## 指标关键字
- `strategy_his_sales`
- `策略昨日销量`

## 指标含义
- 字段类型：`STRING`
- 业务口径：策略昨日销量

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`预测销量与高低峰 / 推荐核查表 / 后端推送`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`预测销量与高低峰 / 推荐核查表 / 后端推送`
- 排查意图：按历史销售扣减、高低峰日期、昨日日期属性、未来日期映射、核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 销售扣减事实 | `dws_chain_scm_material_change_record_df` | 提供近 30 天销售扣减数量。 |
| 2 | 营销日历 | `ads_alg_ieos_marketing_calendar_df.sql` | 提供高峰/低峰和节假日属性。 |
| 3 | 昨日销量与高低峰参考 | `dwd_jxc_store_material_yesterday_sales_df.sql` | 生成昨日销量、高峰销量、低峰销量和最大销量。 |
| 4 | 策略历史销量 JSON | `dwd_jxc_store_material_yesterday_sales_df.sql` | 第二段 SQL 按未来日期生成 `strategy_his_sales` JSON。 |
| 5 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 核查表关联策略历史销量用于展示。 |
| 6 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后策略历史销量字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：原子/历史字段
- 计算/取值规则：先用昨日销量、高峰销量、低峰销量和最大销量作为候选，再按未来日期与昨日日期的高低峰/节假日属性生成每个未来日期的参考销量 JSON。
- 公式/分支：酒水直接使用 `yesterday_sales`；非酒水按 `date_attribute` 和 `festival_holiday` 组合选择 `low_hist_sales`、`high_hist_sales`、`max_sales` 或 `yesterday_sales`，最后 `to_json(map_agg(use_date, calculated_sales))` 生成 `strategy_his_sales`。
- 最源头出处：`dwd_jxc_store_material_yesterday_sales_df` 的昨日销量、高低峰销量和最大销量；日期属性来自 `ads_alg_ieos_marketing_calendar_df.sql`。
- 核查表落表口径：`dwd_jxc_store_material_strategy_his_sales_df` 产出后，`dwd_algo_material_recommend_check_df.sql` 按门店物料关联后透传。
- 策略输入上游：该字段未进入 `dwd_strategy_inputdata_merge_hf.sql` 或订货策略 Python；排查时以历史销量 SQL 和核查表关联为主。

## 排查边界
- 预测监控、BI 同步和飞书任务不作为默认计算路径；除非 case 现象是监控或展示不一致。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
