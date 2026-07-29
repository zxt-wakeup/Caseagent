# 追问工作流

## 目标
- 启动 HDL 进销存 case 归因流水线，保证先对象事实、再代码链路、最后审计收口。
- 本文只调度，不替代路由、查数、代码追溯、审计或输出规则。
- 5 分钟内给 checkpoint；最终答案必须经过 `review 阶段` 门禁。
- 用机器可读证据台账代替会话记忆；程序未给出 `close_allowed=true` 时不得提前结束。

## 职责边界
- `追问工作流`：抽取对象、安排阶段、维护 5 分钟 checkpoint、执行 final gate。
- `路由阶段`：识别 case 类型，决定要读哪些本地资料、字段链路、模块文档和首查表。
- `查数阶段`：只读对象查数、安全约束、模型生成 SQL 的自动校验/确定性修复和查数失败边界。
- `追溯阶段`：代码链路、异常首次出现层级、对象值如何触发业务结果。
- `编排阶段`：把路由、查数、代码追溯候选组装成可审计的内部原因草稿，不新增根因方向。
- `review 阶段`：最终门禁；审计路由、证据闭合、链路折叠和输出契约。规则冲突时以 review 的 `verdict` 和 `rewrite_instruction` 为准。
- `输出阶段`：只负责把已通过审计的结论写成对外中文短答；不新增归因判断。

## 强制流水线
1. 抽取对象：业务日期/跑数日期、门店、物料、异常字段、异常值、期望值、用户线索和受众。
2. 读取 [investigation-routing.md](investigation-routing.md)，运行一次
   `uv run caseagent route`，生成并持续修订内部 `route_plan`。
3. 读取 [evidence-ledger.md](evidence-ledger.md)，在本轮目录初始化
   `evidence_ledger.json`。每个动作前读 `status --compact`，只能从
   `allowed_next_actions` 选择动作；一次对象查询只填一个证据槽。
4. 对象键足够或需要核验对象事实时，读取
   [investigation-query.md](investigation-query.md)。先查结果表或直接上游；
   若结果触发对象粒度升级，先完成升级查询再继续。
5. 读取 [investigation-trace.md](investigation-trace.md)，定位异常首次出现层级，
   并用 `knowledge/code/` 路径、行号或最小代码片段解释触发机制。
6. 冻结 investigation 产物，通过 `uv run caseagent phase-context` 为 challenge、
   draft、review 分别生成并校验只含允许事实的上下文包。后续阶段不能修改调查证据。
7. 读取 [draft.md](draft.md)，基于冻结事实和
   challenge 处置结果写内部原因草稿。最多 3 条原因，完整保留结构化
   `competing_hypotheses` 台账。
8. 最终门禁必须执行：
   - 读取 [review.md](review.md)。
   - 基于用户 case、对象值、代码证据、trace/draft 竞争假设台账和草稿原因，先生成内部 `verdict / blockers / warnings / rewrite_instruction`。
   - `verdict=pass` 后，才能进入 output。
   - `verdict=revise` 时，按 `rewrite_instruction` 重写原因、折叠链路或补证据，再重新运行 review。
   - `verdict=pending_only` 时，必须把结论降级成待确认草稿并写清 failure boundary，再重新运行 review。
   - `verdict=block` 时，不得输出 confirmed；必须补查、改成待确认，或说明被哪个硬门槛阻断，再重新运行 review。
9. 只有 review 已放行的结论，且 `uv run caseagent evidence check-final` 成功、
   台账 `close_allowed=true`，才能读取 [output.md](output.md) 写最终回复。
   对用户不输出内部 review 过程。

## 证据状态驱动的搜索边界
- `evidence_ledger.json` 是唯一证据状态源；不得另在自然语言中维护一份更宽松的 `evidence_state`。每个动作开始前绑定一个 `open_slot`，结束后只记录该槽新增的对象事实、代码机制、反证或边界。
- 通用槽位只描述跨 case 不变的因果闭环；场景差异通过
  `src/caseagent/attribution/resources/evidence_mechanisms.json` 注册机制和有限动作，
  不为每个 case 写一套门禁。
- `route_id=ops_open_goods` 时台账按路由自动激活运营三类关键数据硬门禁。由于订货推荐为 `T+2` 准备，问题日 `T` 的推荐/开货主证据日固定为 `T-2`；必须依次独立完成 `ops_check_result`、`ops_inventory_flow`、`ops_inventory_count_detail`。第一槽只接受 `argo_2.dwd_algo_seal_stock_all_index_df`，并要求 `order_data=T-2` 的对象行同时返回运营推荐量、中台推荐量、算法推荐量和实际订货量；第二槽查询同店同料库存流水；第三槽只接受 `udi.ods_chain_scm_inventory_count_details_df` 门店盘点原始明细。三条 SQL 均须显式覆盖 `T-2..T`，三类数据不得相互替代。只查 `T`、`T-1..T`、漏任一推荐/订货字段或漏盘点明细会被拒绝。confirmed 要求三槽均确认；查询受阻要逐槽记录 blocked 和 failure boundary 后降级为 pending/blocked；任一槽仍 open 时不得收口。三类关键数据完成后，再根据差异补充订单操作日志、收货、策略输入、BOM、损耗率等证据。
- 路由或对象证据确认物料为消耗品时，台账自动激活 `consumables_inventory_count_detail` 硬门禁；必须独立查询目标店料的 `udi.ods_chain_scm_inventory_count_details_df` 原始盘点明细。核查表、理论库存或库存流水不能代填；查询受阻时记录 blocked 和 failure boundary 后仅允许 pending/blocked。`ops_open_goods` 已强制查询同一原始明细时，由 `ops_inventory_count_detail` 覆盖该窄机制，不重复查表。
- 按状态收缩动作范围：
  1. `target_unknown`：允许用 router、模块索引和代码位置索引定位目标。
  2. `target_known`：同时明确链路身份、业务日期和对象粒度；停止默认全仓搜索，只做精确对象查询和目标任务最小代码片段。链路身份未证实时先回退默认主链路，不得用泛词扩大到多个专项链路。
  3. `first_abnormal_layer_known`：把首次异常层作为继续上追的入口；在根因触发事实、触发机制、时间一致性和竞争假设未闭合前不得停止，也不得据此进入 `causal_chain_closed`。
  4. `causal_chain_closed`：仅在“变化事实 + 触发机制 + 时间一致性 + 必要反证/竞争假设”全部闭合后停止横向搜索；首次异常、空值、状态变化或写入时间现象都不能单独触发该状态。
- 扩大表、字段、日期、代码文件或模块范围前，必须记录：未闭合证据槽、上一动作的 failure boundary、预期新增信息，以及当前目标链路为什么不能回答。对象证据触发单物料升级为同店同组时属于强制收敛，不受这条扩搜门禁限制。
- 不设置“一条查询、一个代码读取”等默认动作预算；按未闭合证据和竞争假设决定最小动作。可以停止不产生新信息的同范围重复动作，但不得因此跳过对象粒度升级、同组对比或根因触发事实核验。
- `allowed_next_actions` 同时开放多个互不依赖的查询时，一次生成这些动作各自的 SQL 文件，在同一工具调用内逐条执行并在相邻查询间重新读取紧凑台账；不得为每条独立 SQL 分别唤醒一次模型。依赖上一查询新对象值的 SQL 等结果返回后再生成。
- 单次长输出、连续失败查询、重复命令或不改变 `evidence_state` 的搜索必须进入效率 warning；不得把它们包装成正收益 trajectory turn。

## 5 分钟 checkpoint
- 5 分钟内必须形成 checkpoint：最可能原因、已拿到的对象值证据、下一步最小验证。
- 交互场景可外发 checkpoint，但必须标明“初判/待确认”；自动 loop、批处理、评测 worker 不能把 checkpoint 当最终收口。
- 只要还有 timeout 和对象键，继续查结果表、直接上游和关键代码，直到对象事实闭合或查数明确失败。
- 外发 checkpoint 仍需套用 `输出阶段` 的待确认表达；最终答案必须再走 review。

## 根因停止条件（强制）
- 必须区分三个层次：`用户现象` 是用户最终看到的异常；`首次异常层` 是对象值第一次发生变化的位置；`根因触发事实` 是使首次异常发生的业务事实、配置、输入或源数据变化。
- 首次异常层只用于确定继续上追的入口，不等于根因。只有同时满足以下条件，原因才能标记为 `confirmed`：
  1. 变化事实：找到异常发生前后真正变化的对象事实、配置、输入或源数据。
  2. 触发机制：代码证据说明该变化如何产生首次异常，并继续影响最终结果。
  3. 时间一致性：该事实在正常期与异常期的变化方向和结果一致；若存在恢复期，还必须解释为什么恢复。
  4. 反证一致性：在最小必要范围内检查相邻对象、同类对象或替代解释，没有对象证据推翻当前原因。
  5. 因果完整性：原因同时回答“什么变了”和“为什么会产生当前结果”，不能只描述结果在哪一步变坏。
- 若当前原因仍停留在“为空、为 0、异常、缺失、未进入、未产出、被过滤、延迟、映射失败、状态变化”等结果描述，必须继续追问“是什么对象事实导致了这个结果”。
- 若上游事实因分区、权限、快照或对象键不足无法继续核验，结论必须降级为 `pending`，并写清最小缺口。

## 证据门槛
- 根因必须能落到可核验证据：对象级只读查数结果、用户已给的可核验对象值，或 `knowledge/code/` 文件路径、行号、最小相关代码片段。
- `status=confirmed` 至少需要一条对象事实和一段能解释触发机制的代码证据；只有字段链路、模块文档、表结构、benchmark、gold answer 或通用代码机制时不能 confirmed。
- 字段赋值、状态赋值、过滤条件、透传节点只是追溯节点；必须解释背后的业务事实、配置、窗口、单位、映射或数据质量问题。
- 若对象键齐全但未执行 `uv run caseagent query`，最终只能 `pending`，并在 failure boundary 写清未查或查数失败的环节。
- 多个发现属于“源头事实 -> 传导机制 -> 最终展示/影响”时，必须折叠成一条主因链路；不要拆成多个并列原因。

## 本地资料加载纪律
- case 归因只能使用仓库内 `skills/` 下的本地 skill；不要访问或加载外部 skill。
- 不要一次性读取所有 reference。按阶段加载：路由读 router 指定资料；查数只读当前目标表命中的 schema/代码片段并由模型生成 SQL，不读取预制 SQL 模板；追代码读 trace 指定字段链路、表结构和代码片段。
- 有明确字段时直接查 `knowledge/metric_links/<field>.md`；这些文件只用于定边界和关键任务顺序，不能替代代码证据。
- 有明确异常表时优先看 `knowledge/code/<table>.sql` 的产出逻辑，再看直接上游；不要第一步全仓字段搜索。
- 需要按任务名召回代码时，先查 `knowledge/manifests/code_position_index.jsonl`，再读取对应 `path`。
- 不确定业务模块时，先读 `knowledge/docs/modules/index.json`，用 `aliases`、`trace_entries`、`core_outputs` 收敛范围，再读对应模块 Markdown。
- 表字段含义、分区、口径先查 `knowledge/table_schema/`；表结构只辅助理解，不能作为根因证据。

## 禁止事项
- 不默认触发外部抓码或重新初始化 `knowledge/`。
- 不修改 `knowledge/` 被分析项目代码，除非用户明确要求维护素材。
- 不把 RAG、模块文档、字段链路、表结构、benchmark、gold answer 或“标准答案”当最终根因。
- 不输出未经查数或代码闭合的展示层、页面筛选、操作路径猜测；如确需验证，只写“待确认”并说明缺少哪项证据。
- 5 分钟内不要读完整 SQL/Python 文件，不要第一步全仓搜索字段，不要首轮查询全字段、全天小时和所有上下游。
- 任何本地资料先用 `rg -n` 命中，再读取命中点前后最多 40 行；同一文件单阶段累计不超过 120 行且不得重复读取重叠区间。命中片段不能回答当前证据槽时，记录缺口后再扩大一次，不得从头全文重读。
