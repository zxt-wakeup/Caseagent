# cutoff_flag

该字段存在多个业务模块链路，已从原模块命名文件合并为字段名文件。

---

## 原文件：推荐核查_早截单标识_cutoff_flag.md

# cutoff_flag

## 指标关键字
- `cutoff_flag`
- `早截单标识`

## 指标含义
- 字段类型：`STRING`
- 业务口径：早截单标识

## 指标归属（避免同名混淆）
- 结果表归属：表结构文档声明为 `ads_algo_material_recommend_check_df` 核查结果字段，但当前本仓库 ADS 任务 SQL 未显式 SELECT；排查前需先确认线上表结构和代码版本。
- 订货主模块口径：如果线上确认该字段在核查表存在，先归入 `推荐核查表 / 订货主链路`；如果线上也不存在，则只作为上游同名字段处理。
- 计算来源模块：`门店物料主数据 / 策略输入宽表 / 订货策略`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`门店物料主数据 / 策略输入宽表 / 订货策略`
- 排查意图：按开货频率、早截单/可用日、在途交货日期、策略输入、期初库存和核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 门店物料主数据 | `dwd_jxc_store_material_base_df.sql` | 确认目标门店物料和物流/客户商品关系。 |
| 2 | 开货频率 | `dwd_jxc_scm_store_material_order_freq_hf.sql` | 确认今天是否可开、未来不可开货日和非日配频率。 |
| 3 | 早截单配置解析 | `dwd_jxc_cutoff_material_deal_df.sql` | 确认早截单配置是否按通配符和优先级命中。 |
| 4 | 最终可用日 | `ads_algo_strategy_final_date_df.sql` | 按交期、营业日、直送和早截单形成实际可用日。 |
| 5 | 运营补充配置层 | `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` | 生成开货频率 JSON、供应商和早截单标识。 |
| 6 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 带入交期、备货周期、近期到货和开货输入。 |
| 7 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认早截单标识进入 Python 策略输入。 |
| 8 | 策略路由 | `strategyRoute.py` | 早截单路由在这里决定后续链路。 |
| 9 | 期初库存计算 | `beginningInventory.py` | 早截单销售日和今日预计开货影响可抵扣库存。 |
| 10 | 目标库存计算 | `targetInventory.py` | 早截单会按更远销售日需求计算目标库存。 |
| 11 | 规格和最小起订 | `spec.py` | 早截单存在专属规格处理逻辑。 |
| 12 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认早截单标识或相关状态是否进入核查表展示。 |
| 13 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 当前仓库 SQL 未显式输出该字段，需确认线上版本是否同步。 |

## 计算规则/公式
- 字段性质：配置/路由字段
- 计算/取值规则：早截单命中规则：配置按门店、仓、分类、物料支持通配符匹配，按优先级取第一条；命中后策略输入置 `cutoff_flag=1`，策略路由进入“早截单”。当前仓库 ADS SQL 未显式输出该字段。
- 最源头出处：`argo_2.src_scm_config_field_value_group_hf` 中 `config_code=cutoff` 的配置，经 `dwd_jxc_cutoff_material_deal_df.sql` 解析。
- 策略输入上游：早截单标识先由 `dwd_jxc_cutoff_material_deal_df.sql` 从配置中心解析到门店物料，再由 `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` 写入运营配置层，最后由 `dwd_strategy_inputdata_merge_hf.sql` 以 `COALESCE(cutoff_flag,0)` 合并给 Python；`strategyRoute.py` 只消费该结果决定“早截单”路由，不是配置源头。
- 核查表落表口径：`dwd_strategy_inputdata_yy_feishu_remake_hf.sql` 透传到策略输入，`dwd_strategy_inputdata_merge_hf.sql` 空值补 0，`strategyRoute.py` 用它决定早截单路由；核查 ADS 需核对线上版本是否输出。

## 排查边界
- `cutoff_flag` 在多个策略和监控任务中都会出现；目标表不同，归因入口不同，不能只按字段名混用链路。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。

---

## 原文件：策略输入宽表_早截单标识_cutoff_flag.md

# 早截单标识

## 指标关键字
- 早截单标识
- `cutoff_flag`
- 早截单
- 截单配置

## 指标含义
- 字段类型：策略输入配置字段。
- 业务口径：根据海豹配置和门店物料匹配结果，判断物料是否进入早截单专属策略或库存口径。

## 指标归属（避免同名混淆）
- 主要归因模块：策略输入宽表。
- 关联模块：订货策略、特殊品类策略、推荐核查表。

## 归因范围
- 优先看配置中心、门店物料匹配、策略输入默认值、早截单分支是否被策略消费。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 配置字段类型 | `src_scm_config_field_type_hf`（当前代码快照未包含任务文件） | 确认早截单配置定义。 |
| 2 | 配置字段值 | `src_scm_config_field_value_group_hf`（当前代码快照未包含任务文件） | 确认门店物料命中值。 |
| 3 | 运营配置层 | `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` | 解析供应商、最小起订和早截单相关配置。 |
| 4 | 海豹配置层 | `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` | 合并可用日、目标库存和早截单补充配置。 |
| 5 | 最终策略输入 | `dwd_strategy_inputdata_merge_hf.sql` | 将 `cutoff_flag` 提供给 Python 策略。 |

## 计算规则/公式
- 计算/取值规则：按配置中心门店、物料、分类或通配规则匹配，匹配成功后写入策略输入供早截单分支消费。
- 最源头出处：配置中心字段类型和值组。
- 核查表落表口径：核查表展示 `cutoff_flag` 时透传或消费策略输入结果。

## 排查边界
- 早截单是否命中先查策略输入；推荐量是否受影响再查订货策略库存和销售日处理。
