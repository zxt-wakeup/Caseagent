# predict_order

## 指标关键字
- `predict_order`
- `短保品预测订货量`

## 指标含义
- 字段类型：`DOUBLE`
- 业务口径：短保品预测订货量

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`短保模型 / 推荐核查表 / 后端推送`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`短保模型 / 推荐核查表 / 后端推送`
- 排查意图：按短保物料识别、短保特征样本、Hurdle 模型输出、核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 模型输出 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 短保物料识别 | `dwd_jxc_ultra_short_shelf_life_df.sql` | 确认物料是否按短保/超短保逻辑纳入。 |
| 2 | 短保特征样本 | `ads_algo_short_shelf_items_order_df.sql` | 生成短保订货预测样本和实际下单标签。 |
| 3 | 短保二次特征样本 | `ads_algo_short_shelf_items_order_secondly_df.sql` | 生成补充特征样本。 |
| 4 | Hurdle 模型任务 | `algo_short_shelf_items_order_hurdle`（当前代码快照未包含任务文件） | 产出短保预测订货量模型结果。 |
| 5 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 核查表关联模型输出用于展示。 |
| 6 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后短保预测字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生指标
- 计算/取值规则：短保预测订货量，核查表不重算；直接取短保 Hurdle 模型输出的 `predict_order`。
- 公式/分支：核查表按 `shop_id + material_code` 关联模型结果；模型表同一粒度多条时按 `GROUP BY shop_id, material_code, predict_order` 保留结果，不在核查 SQL 内做二次聚合。
- 最源头出处：`dwd_short_shelf_items_order_hurdle_model_di.predict_order`。该字段是模型输出，继续追溯应进入短保模型/特征任务，而不是订货策略 Python。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 在最终 SELECT 阶段关联短保模型表后透传，后续替换物料和规则处理不重算。
- 策略输入上游：该字段未进入 `dwd_strategy_inputdata_merge_hf.sql` 或订货策略 Python；排查时以短保模型输出和核查表关联为主。

## 排查边界
- 预测监控、BI 同步和飞书任务不作为默认计算路径；除非 case 现象是监控或展示不一致。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
