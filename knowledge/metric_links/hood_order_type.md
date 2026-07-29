# hood_order_type

## 指标关键字
- `hood_order_type`
- `短保品订货标识`

## 指标含义
- 字段类型：`STRING`
- 业务口径：短保品订货标识

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`特殊品类策略 / 消耗品策略 / 订货策略`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`特殊品类策略 / 消耗品策略 / 订货策略`
- 排查意图：特殊品类按主数据和配置先判断路由，再看对应特殊输入，进入策略输入后由 Python 路由、目标库存、期初库存、规格和兜底改写结果。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 门店物料主数据 | `dwd_jxc_store_material_base_df.sql` | 确认分类、保质期、单位、频率和可开货关系。 |
| 2 | 运营/海豹配置 | `src_scm_config_field_value_group_hf`（当前代码快照未包含任务文件） | 确认短保、早截单、水位线、消耗品或特殊参数配置是否命中。 |
| 3 | 消耗品路由 | `dwd_jxc_consumables_strategy_deal_df.sql` | 消耗品/小料台先确认标签和配置路径。 |
| 4 | 消耗品物料优先级 | `dwd_material_relate_priority_df_wastage_strategy.sql` | 确认物料集内本次采样或推荐的优先物料。 |
| 5 | 消耗品候选消耗 | `dwd_consume_material_change_df`（当前代码快照未包含任务文件） | 按盘点、库存变动和策略路由形成消耗候选。 |
| 6 | 消耗品库存目标 | `dwd_small_start_inventory_df.sql` | 计算单桌消耗、理论库存、目标库存和推荐基线。 |
| 7 | 短保订货输入 | `ads_algo_short_shelf_items_order_df.sql` | 短保品检查保质期、近期下单和过期风险。 |
| 8 | 冷冻开货日库存 | `ads_frozen_open_daystock_df.sql` | 冷冻兜底先确认开货日理论库存基础。 |
| 9 | 冷冻参考订货 | `ads_frozen_reference_order_df.sql` | 确认冷冻覆盖周期内参考订货。 |
| 10 | 非日配备货天数 | `dws_algo_day_diff_df.sql` | 确认下个订货日、不可开货日和备货天数。 |
| 11 | 冷冻兜底结果 | `ads_frozen_under_logic_order_df.sql` | 用参考订货减理论期初库存形成冷冻兜底推荐和分组。 |
| 12 | 果蔬保鲜输入 | `dwd_algo_fruit_vegetable_new_df.sql` | 果蔬保鲜检查理论库存、盘点、参考订货和上下限。 |
| 13 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 把特殊输入合并到普通策略输入。 |
| 14 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认特殊字段和配置是否进入 Python。 |
| 15 | 策略路由 | `strategyRoute.py` | 确认是否走短保、冷冻、早截单、消耗品、非日配等特殊链路。 |
| 16 | 目标库存计算 | `targetInventory.py` | 特殊品类目标库存可能覆盖普通预测口径。 |
| 17 | 期初库存计算 | `beginningInventory.py` | 特殊品类可能在实时库存、理论库存和未来到货间选择。 |
| 18 | 规格和最小起订 | `spec.py` | 短保、早截单、冷冻等存在不同取整和最小起订规则。 |
| 19 | 兜底和特殊修正 | `hood.py` | 压低、抬高、置零或兜底特殊品类结果。 |
| 20 | 结果输出组装 | `outputData.py` | 确认特殊策略结果是否成为最终推荐。 |
| 21 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认特殊状态、订单类型和展示字段。 |
| 22 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后特殊字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生状态字段
- 计算/取值规则：取兜底日志中的 `hood_order_type`，表示兜底选择了哪类订货依据。主要分支包括：历史常用订货采纳率高时为“常用订货量”；当天在途同时超过高峰均销和预测两倍时为“昨日囤货”；指定鲜切肉走预测时为“鲜切肉”；库存可信时按 `new_target_inventory` 与 `min_cot/max_cot * sales_volume` 比较做兜底加量或减量并标记“库存可信”；库存不可信时按备货窗口销量作为推荐基线并标记“库存不可信”；果蔬/短保大单位或小单位早截单时标记“果蔬保鲜大单位订货”或“果蔬保鲜小单位订货”；没有有效订货单位时标记“无订货单位”。
- 公式/分支：库存可信分支中，若 `new_target_inventory < min_cot * sales_volume` 则补到最低周转；若 `new_target_inventory > max_cot * sales_volume` 则压到最高周转；低采纳门店还会按历史开货组合选择与推荐基线最接近的历史值，异常修正再按昨日偏差、近 7 日平均偏差和近 30 日最大/最小订货量裁剪。
- 最源头出处：直接写入节点是 `hood.py`，但其输入来自 `dwd_strategy_inputdata_merge_hf.sql`，不能把 Python 文件当业务源头。
- 策略输入上游：高低峰均销、最大销量、日期属性、推荐偏差和历史订货习惯来自 `dwd_algo_material_inspec_hood_df`；近期下单/出库来自 `dwd_jxc_sale_stock_change_base_hf.sql`；果蔬/短保的 `base_recommend1/spec_order_unit/fruit_order_type` 来自 `dwd_algo_fruit_vegetable_new_df`；兜底上下限和特殊用量来自 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 解析的配置中心表。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 解析 `calc_log.hood.hood_order_type` 后输出。

## 排查边界
- 特殊路径不是普通预测/库存全链路的替代；若特殊输入不能解释，再回到预测、库存、BOM 或主数据模块扩展。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
