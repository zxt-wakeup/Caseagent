# beginning_inventory

该字段存在多个业务模块链路，已从原模块命名文件合并为字段名文件。

---

## 原文件：推荐核查_期初库存_beginning_inventory.md

# beginning_inventory

## 指标关键字
- `beginning_inventory`
- `期初库存`

## 指标含义
- 字段类型：`STRING`
- 业务口径：期初库存

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`库存与在途 / 策略输入宽表 / 订货策略`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`库存与在途 / 策略输入宽表 / 订货策略`
- 排查意图：按库存源、在途源、替换物料集汇总、库存变动基础表、理论库存、策略输入、Python 期初库存和核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 库存查询源快照 | `src_seal_stock_scm_inventory_day_di`（当前代码快照未包含任务文件） | 库存流水缺失时的库存兜底来源，先确认源分区和库存字段。 |
| 2 | 库存流水小时快照 | `dwd_stock_goods_inventory_snapshot_di.sql` | 按小时切点取最新库存流水或库存查询兜底，形成单物料实时库存。 |
| 3 | 替换物料集库存汇总 | `dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql` | 将同组可替代物料库存按换算比例汇总并回填。 |
| 4 | 在途订单快照 | `dwd_stock_goods_ontheway_snapshot_hf.sql` | 按订单、签收、取消状态和单位换算形成单物料在途。 |
| 5 | 当天签收补充 | `dwd_stock_opengoods_signfor_hi.sql` | 补充当天库存快照后发生的开货收货入库。 |
| 6 | 替换物料集在途汇总 | `dwd_stock_opengoods_ontheway_material_replace_hf.sql` | 把在途和当天签收按替换物料集聚合并回填。 |
| 7 | 库存变动基础表 | `dwd_jxc_sale_stock_change_base_hf.sql` | 以门店物料主数据为主表合并接收、销售、库存、在途和历史开货。 |
| 8 | 盘点明细源 | `src_chain_scm_inventory_count_details_df`（当前代码快照未包含任务文件） | 涉及盘点、盘差和最近盘点日时先确认明细回抽。 |
| 9 | 最近盘点异常判断 | `dwd_algo_inventory_count_isnormal_df.sql` | 判断盘点是否受收货异常影响，供理论库存修正。 |
| 10 | 理论库存 | `dwd_algo_theory_stock_df.sql` | 从最近盘点、盘差、到货和高低峰消耗滚动计算理论库存。 |
| 11 | 每日进销事实 | `ads_jxc_scm_shop_material_purchase_sales_df.sql` | 核查表近期到货、销售/消耗和预计到货展示的直接来源。 |
| 12 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 把库存、在途、盘点、理论库存和进销事实带入策略输入。 |
| 13 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认库存相关字段是否进入 Python 策略输入。 |
| 14 | 期初库存计算 | `beginningInventory.py` | 把实时库存、在途、今日到货、理论库存和交期转成销售日前可抵扣库存。 |
| 15 | 扣减计算 | `deduct.py` | 目标库存扣减期初库存后形成基础推荐差额。 |
| 16 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认库存、在途、盘点和理论库存最终展示及状态解释。 |
| 17 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后库存相关字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：当前版本占位字段
- 计算/取值规则：当前核查表链路中 `new_beginning_inventory` 写入 `NULL`，未把策略期初库存落为该展示字段；需要看期初库存请追 `fc_inv.beginning_inventory`。
- 最源头出处：`dwd_algo_material_recommend_check_df.sql` 当前版本。
- 策略输入上游：`beginningInventory.py` 的输入来自 `dwd_strategy_inputdata_merge_hf.sql`；其中 `inventory/receive/sell/trans_inventory/recommend_list/sale_out_list/residue` 由 `dwd_strategy_inputdata_normal_remake_hf.sql` 从 `dwd_jxc_sale_stock_change_base_hf.sql` 取入，`real_inventory` 来自 `dwd_stock_goods_inventory_snapshot_di.sql`，`logistic.leading_time` 来自 `udi.src_gyl_t_base_organization_df`，`is_deal_busi_day/day_nums` 来自 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 的可用日配置。
- 核查表落表口径：ADS 层透传 DWD 当前占位结果；如果线上非空，必须先核对线上 SQL 版本。

## 排查边界
- 库存路径只保留会改变期初库存、理论库存、在途或展示口径的节点；库存监控、BI 汇总和飞书推送只在 case 现象指向它们时再进入。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。

---

## 原文件：订货策略_期初库存_beginning_inventory.md

# 期初库存

## 指标关键字
- 期初库存
- `fc_inv`
- `beginning_inventory`
- 可抵扣库存

## 指标含义
- 字段类型：策略过程衍生指标。
- 业务口径：表达销售日前可抵扣的库存、在途和预计到货，是目标库存转推荐量的供给侧核心。

## 指标归属（避免同名混淆）
- 主要归因模块：订货策略。
- 结果表边界：推荐核查表可展示期初库存或从日志解析库存过程；本文解释策略计算时如何确定可抵扣库存。

## 归因范围
- 优先看实时库存、在途、今日预计到货、交期、早截单、消耗品口径和理论库存兜底。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 库存快照 | `dwd_stock_goods_inventory_snapshot_di.sql` | 提供实时库存。 |
| 2 | 在途快照 | `dwd_stock_goods_ontheway_snapshot_hf.sql` | 提供未到货订单和在途数量。 |
| 3 | 策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 合并库存、在途、交期和业务配置。 |
| 4 | 期初库存计算 | `beginningInventory.py` | 计算销售日前可抵扣库存。 |
| 5 | 扣减计算 | `deduct.py` | 用目标库存减期初库存形成基础订货量。 |

## 计算规则/公式
- 计算/取值规则：常规口径将实时库存、销售日前窗口内在途和预计到货作为可抵扣库存；早截单、消耗品或特殊品类可能切换库存使用口径。
- 最源头出处：库存快照、在途快照、交期配置和策略输入宽表。
- 核查表落表口径：核查表消费策略结果或解析日志，不重新定义期初库存规则。

## 排查边界
- 若对象库存源值正确但推荐量仍异常，应继续看目标库存、扣减和规格；若核查字段展示异常，回到推荐核查文档。
