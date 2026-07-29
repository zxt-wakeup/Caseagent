# base_recommend1

## 指标关键字
- `base_recommend1`
- `推荐实际订货量`

## 指标含义
- 字段类型：`DOUBLE`
- 业务口径：推荐实际订货量

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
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
- 字段性质：核查表展示衍生字段。
- 计算/取值规则：当前核查表字段名为 `base_recommend1`，但落表取值是 `calc_log.hood.his_recommend`，不是日志里的 `hood.base_recommend1`。策略日志里的 `base_recommend1` 是果蔬/短保大单位或小单位兜底时用于重新做规格换算的“考虑历史开货量的基本推荐量”；核查表展示字段实际表达历史开货量。
- 公式/分支：核查展示值 = `GET_JSON_OBJECT(calc_log,'$.hood.his_recommend')`；策略计算中若 `spec_order_unit` 为大单位或小单位订货，且对应果蔬/短保早截单兜底命中，则 `new_recommend_num = spec(base_recommend1)`，否则该输入不直接决定最终推荐量。
- 最源头出处：`his_recommend` 与 `base_recommend1` 均来自 `dwd_algo_fruit_vegetable_new_df`，经 `dwd_strategy_inputdata_normal_remake_hf.sql` 进入 `dwd_strategy_inputdata_merge_hf.sql`；`hood.py` 只是消费这些字段并写入 `calc_log.hood`。
- 策略输入上游：`dwd_algo_fruit_vegetable_new_df` 是果蔬保鲜/短保特殊输入；同一轮兜底还会使用 `dwd_algo_material_inspec_hood_df` 的高低峰、日期属性、历史订货习惯，`dwd_jxc_sale_stock_change_base_hf.sql` 的近期下单/出库，`dwd_jxc_store_material_sale_data_df.sql` 的物料销售和新品信息，以及 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 解析的兜底/安全库存配置。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 解析 `calc_log.hood.his_recommend` 后落到 `base_recommend1`；排查时如果要看策略实际用于兜底换算的基本推荐量，需要同时看 `calc_log.hood.base_recommend1`。

## 排查边界
- 推荐路径保留会实际计算、选择、改写、过滤或同步结果的节点；普通监控报表和历史备份不进入首轮。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
