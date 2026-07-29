# recommendunitcode

## 指标关键字
- `recommendunitcode`
- `推荐单位编码`

## 指标含义
- 字段类型：`STRING`
- 业务口径：推荐单位编码

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`门店物料主数据 / 策略输入宽表`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`门店物料主数据 / 策略输入宽表`
- 排查意图：按基础配置到主数据、再到策略输入和核查展示的顺序排查；主数据自身不计算推荐量，只决定对象、分类、单位和开货边界。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 智能开货店物料配置 | `src_jxc_scm_open_goods_shop_material_df`（当前代码快照未包含任务文件） | 确认目标门店物料是否有显式可开货配置。 |
| 2 | 智能开货店分类配置 | `src_jxc_scm_open_goods_shop_category_df`（当前代码快照未包含任务文件） | 显式店物料不存在时，确认是否由门店分类配置展开。 |
| 3 | 物料分类关系 | `src_jxc_scm_material_category_rel_df`（当前代码快照未包含任务文件） | 确认一级/二级分类、父分类、温区和策略路由基础。 |
| 4 | 门店组织关系 | `ads_algo_gyl_base_organization_day_df.sql` | 确认门店编码、城市、客户编码、营业状态和组织范围。 |
| 5 | 开货频率 | `dwd_jxc_scm_store_material_order_freq_hf.sql` | 确认门店物料是否有开货频率及黑名单/运营频率覆盖。 |
| 6 | 物料单位码表 | `dwd_jxc_scm_material_unit_base_df.sql` | 确认基本单位、开货单位和单位换算比例。 |
| 7 | 门店物料主数据 | `dwd_jxc_store_material_base_df.sql` | 汇总可开货对象、分类、单位、客户商品关系和最小起订量，是下游入链基础。 |
| 8 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 以主数据为主表，合并库存、预测、BOM 和特殊策略输入。 |
| 9 | 运营补充配置层 | `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` | 补充开货频率 JSON、供应商、最小起订和早截单标识。 |
| 10 | 海豹配置回抽层 | `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` | 补充目标库存、规格、水位线、安全库存和兜底配置。 |
| 11 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 以基础事实层为主表合并配置层，供 Python 策略读取。 |
| 12 | 策略路由 | `strategyRoute.py` | 主数据分类、订单类型和特殊标识在这里决定后续计算链。 |
| 13 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认主数据字段是否在核查表中透传或参与状态解释。 |
| 14 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后目标对象是否仍保留。 |
| 15 | 后端产品化推送 | `de_ads_algo_material_recommend_check_df_product`（当前代码快照未包含任务文件） | 仅当核查 ADS 正常但后端展示异常时检查字段同步。 |

## 计算规则/公式
- 字段性质：原子/规格字段
- 计算/取值规则：推荐单位编码，来自策略规格模块选中的开货单位编码；问题数据中存在唯一回补单位时用回补单位编码覆盖。
- 最源头出处：策略过程日志中的推荐规格编码，由 `spec.py` 从门店可开规格配置和单位换算关系中挑选后写入。
- 策略输入上游：`spec.py` 的输入来自 `dwd_strategy_inputdata_merge_hf.sql`；其中 `spec` 来自 `dwd_jxc_store_material_base_df.sql` 的客户商品/可开规格，`bom` 来自 `dwd_strategy_inputdata_normal_remake_hf.sql` 汇总的 `src_jxc_scm_material_unit_conversion_df` 与单位码表，`unit_no` 来自 `dwd_algo_material_strategy_optimize_df`，供应商/最小起订来自 `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` 的 `src_algo_material_min_quantity_df`，规格取整阈值来自 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 的 `specround` 配置。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 用 `only_unit_source` 回补后输出。

## 排查边界
- 主数据字段先按对象能否入链、分类/单位/频率是否正确排查；不要从所有下游报表中按同名字段扩散。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
