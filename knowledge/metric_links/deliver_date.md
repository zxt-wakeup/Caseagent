# deliver_date

## 指标关键字
- `deliver_date`
- `预计交货日期`

## 指标含义
- 字段类型：`STRING`
- 业务口径：预计交货日期

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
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
| 5 | 在途交货日期 | `dwd_stock_goods_ontheway_snapshot_hf.sql` | 确认订单交货日期、签收和取消状态。 |
| 6 | 替换物料集在途汇总 | `dwd_stock_opengoods_ontheway_material_replace_hf.sql` | 确认今日/未来在途窗口和替换物料影响。 |
| 7 | 运营补充配置层 | `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` | 生成开货频率 JSON、供应商和早截单标识。 |
| 8 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 带入交期、备货周期、近期到货和开货输入。 |
| 9 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认日期/频率字段进入 Python 策略输入。 |
| 10 | 策略路由 | `strategyRoute.py` | 早截单、非日配和特殊品类路由在这里决定后续链路。 |
| 11 | 期初库存计算 | `beginningInventory.py` | 交期、销售日和在途周期影响可抵扣库存。 |
| 12 | 目标库存计算 | `targetInventory.py` | 非日配或早截单会按周期需求计算目标库存。 |
| 13 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认开货日、交货日、备货天数和可用日展示。 |
| 14 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后时间类字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生/配置指标
- 计算/取值规则：预计交货日期 = `计算日 + logistic.leading_time`，写入 `calc_log.str_deliver_date`。该日期只表示原始交期交货日；策略销售日/可用日会继续叠加解冻/加工时间和可用日配置。
- 公式/分支：`leading_time_new = leading_time + work_time + 0`（直送）或 `leading_time + work_time + day_nums`（配置当天到当天用）或 `leading_time + work_time + 1`（默认晚上到货）；`final_date = 计算日 + leading_time_new`。因此 `deliver_date` 与 `final_date` 不能混用。
- 最源头出处：`logistic.leading_time` 来自 `udi.src_gyl_t_base_organization_df.arrival_period`，经 `dwd_strategy_inputdata_normal_remake_hf.sql` 写成 `logistic` JSON；`work_time/stock_days` 来自门店物料开货配置，经 `dwd_jxc_store_material_base_df.sql` 入宽表；`day_nums/is_deal_busi_day` 来自海豹 `dhhkyr` 配置。
- 策略输入上游：`dwd_strategy_inputdata_merge_hf.sql` 合并交期、开货频率、早截单和可用日配置后给 `targetInventory.py`；Python 只计算展示日期和销售日，不是配置源头。
- 核查表落表口径：核查表从 `calc_log.str_deliver_date` 或相关策略日志解析后落表，ADS 层透传。

## 排查边界
- 时间类字段要先分清是频率/交期计算问题还是展示同步问题；展示同步异常才进入后端推送。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
