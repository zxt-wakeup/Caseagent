# tgt_inv

## 指标关键字
- `tgt_inv`
- `tgt_inv`

## 指标含义
- 字段类型：`UNKNOWN`
- 业务口径：tgt_inv

## 指标归属（避免同名混淆）
- 结果表归属：非当前 `ads_algo_material_recommend_check_df` 核查结果字段，属于策略过程或上游追溯关键词。
- 订货主模块口径：只有当 case 需要解释核查表背后的计算过程时，才从核查表链路扩展到该关键词；不能把它当作 ADS 结果字段。
- 计算来源模块：`订货策略 / 推荐核查表 / 后端推送`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`订货策略 / 推荐核查表 / 后端推送`
- 排查意图：按策略输入宽表、策略路由、目标库存、期初库存、扣减、安全库存、规格、兜底、输出、推荐结果落表、核查表和后端推送的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 确认主数据、库存、预测、BOM 和特殊输入是否已经合并。 |
| 2 | 运营补充配置层 | `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` | 确认开货频率、供应商、最小起订和早截单标识。 |
| 3 | 海豹配置回抽层 | `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` | 确认目标库存上下限、规格、水位线、安全库存和兜底配置。 |
| 4 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | Python 策略直接读取的最终输入。 |
| 5 | 策略入口 | `run_strategy.py` | 确认批次、分区、策略包和配置文件。 |
| 6 | 策略编排 | `strategyFlow.py` | 加载策略模块并按路由执行。 |
| 7 | 策略路由 | `strategyRoute.py` | 按分类、配置和特殊标识决定具体计算链。 |
| 8 | 目标库存计算 | `targetInventory.py` | 形成销售日或备货周期内需要保有的库存。 |
| 9 | 期初库存计算 | `beginningInventory.py` | 形成销售日前可抵扣库存。 |
| 10 | 扣减计算 | `deduct.py` | 目标库存减期初库存形成基础订货量。 |
| 11 | 安全库存修正 | `safeInventory.py` | 对部分品类补充安全库存相关修正。 |
| 12 | 规格和最小起订 | `spec.py` | 把基本单位结果转换成开货单位并执行取整/最小起订。 |
| 13 | 兜底和上下限修正 | `hood.py` | 按历史、周转、异常值和特殊品类做压低、抬高或置零。 |
| 14 | 门店级后处理 | `postProcess.py` | 处理门店级合并订货、物料优先级和供应商约束。 |
| 15 | 运筹后处理 | `postOrProcess.py` | 在有约束优化时改写部分品类结果。 |
| 16 | 结果输出组装 | `outputData.py` | 按运筹、后处理、兜底、规格优先级选择最终推荐量。 |
| 17 | 推荐结果 DWD | `dwd_material_recommend_num_di.sql` | 汇总策略批次输出，打上版本和小时分区。 |
| 18 | 推荐结果 ADS | `ads_material_recommend_num_di.sql` | 合并平滑订货加量，形成核查表直接消费的推荐主结果。 |
| 19 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 解析策略输出和基础事实，生成推荐、状态解释和是否下发。 |
| 20 | 替换物料处理 | `dwd_algo_material_recommend_check_deal_replace_df.sql` | 替换物料集场景聚合库存、领用和理论库存展示。 |
| 21 | 核查规则处理 | `dwd_algo_material_recommend_check_deal_rule_df.sql` | 按规则配置和 UDF 写入最终规则值。 |
| 22 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 执行 14 点前下发过滤、成品菜过滤和替换物料集过滤。 |
| 23 | 后端产品化推送 | `de_ads_algo_material_recommend_check_df_product`（当前代码快照未包含任务文件） | ADS 正常但后端展示异常时检查字段同步。 |

## 计算规则/公式
- 字段性质：策略过程字段
- 计算/取值规则：目标库存过程日志。常规公式为：单日目标库存 = 预测量 * (1 + 损耗率) + 预测标准差 * 标准差系数；安全天数目标库存 = 安全天数窗口内预测量 * (1 + 损耗率) 加权和；不可开货目标库存 = 不可开货窗口内预测量 * (1 + 损耗率) + 标准差衰减项；最终目标库存取以上最大值，再受目标库存上下限、非日配和消耗品覆盖。
- 最源头出处：`targetInventory.py`。
- 策略输入上游：`targetInventory.py` 的输入来自 `dwd_strategy_inputdata_merge_hf.sql`，存在上游输入时继续追溯；若无上游输入则该 Python 文件内部衍生逻辑可视为源头；该宽表从 `dwd_strategy_inputdata_normal_remake_hf.sql` 取 `fc_list`、`logistic`、`dish_status`、`avg_hight_dailysales`、`avg_low_dailysales`、`max_qty`、`material_sale`、`onthewaynum`、`day_diff`、`final_inventory/if_clutter` 等基础事实，从 `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` 取 `order_freq`、`cutoff_flag`、供应商/最小起订配置，从 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 取目标库存上下限、酒水系数和可用日配置；再往上分别落到预测融合、库存/在途、门店物料、开货频率、早截单和配置中心表。
- 核查表落表口径：核查表不直接输出完整 `tgt_inv`，只从 `calc_log.tgt_inv` 解析目标库存相关字段。

## 排查边界
- 推荐路径保留会实际计算、选择、改写、过滤或同步结果的节点；普通监控报表和历史备份不进入首轮。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
