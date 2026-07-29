# 独立 Review 门禁

## 目标
- 审计已有排查产物和 `编排阶段` 产出的原因草稿，不重新归因、不替代 `追问工作流` 查数追代码。
- 防止复杂 case 把阶段性排查结果残留为多个并列原因。
- 最终交付前反向检查 `输出阶段` 是否真正落实；未落实时必须重写答案。
- 作为追问工作流的 mandatory final gate；最终答案是否能发出以 review 的
  `verdict` 为准。

## 强制门禁协议
- 最终回复用户前必须先形成内部原因草稿，再运行本 review；不能边写最终答案边“顺手自检”。
- review 必须在与 investigation、challenge、draft 分离的 fresh/ephemeral
  上下文中执行；启动前用
  `uv run caseagent phase-context validate --phase review` 校验只读上下文包。
  不得携带前序自然语言思考过程，只读取冻结证据、假设处置和 draft artifact。
- review 输入必须包含：用户原 case、`route_plan`、`query_result` 或 failure boundary、带结构化 `competing_hypotheses` 的 `trace_candidates` 和 `cause_draft`、代码证据、目标输出受众。
- 内部必须显式产出 `verdict / blockers / warnings / rewrite_instruction`。
- `verdict=pass`：允许把已审计结论交给 `输出阶段` 做最终表达。
- `verdict=revise`：必须先按 `rewrite_instruction` 重写，必要时折叠链路或补齐证据边界，然后重新运行 review。
- `verdict=pending_only`：必须把结论改为待确认，写清 failure boundary 和下一步最小验证，然后重新运行 review。
- `verdict=block`：不得输出 confirmed；必须补查、删掉硬错误结论或改成待确认后重新运行 review。
- 发现需要新增或改写对象事实时不得在 review 内修补；必须调用带 `--reset-slot` 的台账 `reopen` 返回 investigation，只让该证据、依赖证据、引用它的假设和下游阶段产物失效。
- 若证据不变，只需折叠重复原因、调整业务表达或按 `rewrite_instruction` 改稿，调用不带 `--reset-slot` 的 `reopen` 局部返回 draft；不得递增证据 revision 或重跑 investigation/challenge。
- 对用户最终回复不输出本 review 过程；只输出重写并套用 output 后的答案。

## 使用时机
- 最终回复用户前，尤其是准备写 `confirmed`、原因超过 1 条、链路包含源事实/中间加工/最终展示多个层级时。
- 用户要求“类似截图短答”“最终原因”“给研发/运产可读结论”时。
- 排查中出现早期假设、补充核验、反证切换、下游展示文案或状态透传时。

## 审计输入
- 用户原 case 和已查到的对象值。
- 已读 reference、字段链路、表结构和代码片段。
- 查数结果摘要：表、分区、对象键、关键字段值、失败边界。
- `编排阶段` 产出的 `cause_draft` 或准备输出的原因列表。
- trace 与 draft 的结构化 `competing_hypotheses` 台账：每项 `candidate / disposition / evidence / gap`。

## Pass 1: Route Review
- 新 case 可以走自定义路由；`references/` 不是封闭全集。
- 检查 router 是否执行 `uv run caseagent route`，并保留一个主路由、至多一个辅助路由；未执行时标 `warning`，主/辅路由超过边界时标 `revise`。
- 普通推荐、开货、核查表问题若切到注册表中的任何 `side_chain` 或 `consumer_chain`，必须有显式任务、结果表对象行或实际消费代码证明专项链路身份；只有泛词命中时标 `blocker`。运营清单型模块没有专项计算任务时，只允许路由到当前主数据/BOM/单位/库存入口，不能 confirmed 为专项算法原因。
- 已知强触发词命中时，检查必读 reference 是否已读：开货、订货、缺货、过期、积压、周转、盘点、收货、库存流水、BOM、损耗率必须读 `ops-playbook.md`。
- `route_id=ops_open_goods` 时，按“推荐为 `T+2` 准备”检查时间语义：问题日 `T` 的推荐/开货主证据必须来自 `T-2`。必须分别审计三个独立查询：`dwd_algo_seal_stock_all_index_df` 的运营推荐量、中台推荐量、算法推荐量和实际订货量；同店同料库存流水；`udi.ods_chain_scm_inventory_count_details_df` 门店盘点原始明细。三条查询都要通过 `T-2..T` 窗口校验，不得以其他表互相代替；任一槽未确认或未明确记录查询阻断边界，均不得 `pass`。
- 未命中已知路由时，必须有自定义路由说明：首查层级、推断理由、最小验证计划和回退条件。
- 缺自定义路由说明时标 `warning`；已知强触发词漏读 reference 时标 `blocker`。

## Pass 2: Evidence Review
- `confirmed` 必须同时有对象值证据和解释触发机制的 `knowledge/code/` 代码证据。
- 对象键齐全却未执行 `uv run caseagent query`，只能输出 `pending`，并写清查数失败或未执行边界。
- 字段链路、模块文档、表结构、benchmark、gold answer、状态文案和通用代码分支只能做入口或传导证据，不能单独支撑 confirmed。
- 代码证据必须包含文件路径、行号或最小代码片段；只有文件名不够。
- 逐项对照 trace 与 draft 的 `competing_hypotheses`：候选不得丢失或被静默改写；`selected` 必须与主因一致且有区分性对象/代码证据；`refuted` 必须有排除证据；`pending` 必须有具体 gap。台账缺项或不一致时设 `verdict=revise`。
- 任何仍能完整解释现象或改变根因分支的候选仍为 `pending` 时不得 `pass`：证据可补则 `verdict=revise`，证据不可得则 `verdict=pending_only`。被反证方向只留在内部台账，不得重新进入最终原因。
- 若答案用“当前源明细非 0、但中间聚合/覆盖层为 0”作为 pending 边界或反证依据，必须检查是否已核验该明细表是代码实际上游、分区/运行快照一致、join key/mapping key 和过滤条件闭合；未核验时 `verdict=revise` 或 `pending_only`，rewrite_instruction 收敛到源表等价性和映射/过滤断点。
- 交易/营业额驱动的消耗品异常若要 confirmed 或高置信 pending，必须有首次对象级缺失、空门店键、映射失败、过滤掉或聚合归零的代码/对象证据；下游覆盖表、核查表和字段赋值只能证明传导。
- 路由或对象证据确认物料为消耗品时，检查 `consumables_inventory_count_detail` 是否已由 `udi.ods_chain_scm_inventory_count_details_df` 的独立目标店料查询确认，或已记录明确阻断边界；槽位仍 open 时 verdict 必须为 block，查询 blocked 时只能放行 pending/blocked。

## Root Depth Gate（主门禁）
- 审计每条 `cause_draft` 时，分别识别：`symptom`（最终现象）、`first_abnormal_layer`（首次异常位置）、`root_trigger`（发生变化并触发异常的对象事实）和 `propagation`（该事实如何经代码传导到最终现象）。
- 先核验三个对齐条件：
  - `route_identity`：专项链路必须由显式任务、结果表对象行或实际消费代码证明；泛词和文档标题不能代替。
  - `time_alignment`：业务日、计算日、销售日、分区日、小时快照和源事件时间必须按代码实际消费关系对齐。
  - `grain_alignment`：菜品、单物料、替换物料组、店物料、订单/任务和聚合指标粒度必须一致；跨粒度转换必须有对象值与代码证据。
- 对齐条件未闭合且最小证据仍可取得时设 `verdict=revise`；因分区、权限、快照或对象键不可得时设 `verdict=pending_only`。
- 出现以下任一情况时，不得 `verdict=pass`：
  1. `root_trigger` 与 `first_abnormal_layer` 实际是同一个下游结果值，且没有更上游触发事实。
  2. 原因只回答“在哪一步变坏”，没有回答“为什么这一步会变坏”。
  3. `confirmed` 只依赖“对象值异常 + 通用代码分支”，但缺少异常前后发生变化的上游输入事实。
  4. 存在正常期、异常期或恢复期，但当前原因不能同时解释这些状态。
  5. 当前原因与相邻对象、同店同组对象或其他已查对象值冲突。
  6. 使用当前表的回填结果、最新分区或当前快照解释历史跑批，却没有证明它与当时消费快照等价。
  7. 仍有一个能完整解释现象的竞争假设，但没有同对象、同业务时点或同运行快照的区分性证据将其排除。
- 台账中的 `root_trigger_fact` 还必须具有非空 `changed_object / before_value / after_value`，且前后值不同；只把浅层现象换成 `source_data_change` 标签不能通过。
- 命中第 1-5、7 项且最小对象/代码证据仍可取得时设 `verdict=revise`；证据不可得时设 `verdict=pending_only`。命中第 6 项时必须补运行时快照等价性，否则设 `verdict=pending_only`。草稿仍坚持与已知对象值或反证相反的 confirmed 时设 `verdict=block`。
- 通用代码、最终结果值、先被发现或叙述更顺都不构成区分性证据。若对象值已推翻用户前提且跨层没有异常，只输出事实校正，不得另造异常链。
- 执行原因句测试：删除表名、字段名和代码名后，如果只剩“数据为空、状态异常、任务延迟、被过滤”等技术现象，说明仍未到业务根因，设为 `verdict=revise`。

### 同组选择专项门禁
- 一旦结果、状态或代码消费关系出现“同组其他物料开货、替换组、首选物料、组内顺位、BOM 组内选择”等信号，`confirmed` 前必须取得同店、同组、同业务时点的对象证据。
- 最小证据必须覆盖：目标物料与实际入选物料、异常前后组内顺位、实际承接需求的物料，以及导致顺位变化的排序输入；并用代码证明这些输入参与了选择和需求分配。
- 只查目标物料的空预测、异常状态或推荐为 0，不足以排除“需求被同组物料承接”。证据仍可补时设 `verdict=revise`；同组键、历史快照或排序输入不可得时设 `verdict=pending_only`。

### 平台/任务延迟专项门禁
- 只有以下五类证据同时闭合，才允许把平台、依赖或任务延迟写成 confirmed 根因：任务实例时间线、下游实际消费分区/小时、消费时点的历史可见值、同批对象影响范围、资格/映射/过滤/同组排序等业务竞争假设的处置结果。
- 事后写入时间、当前补齐数据、任务耗时长、重跑恢复或单对象缺行只能触发延迟假设，不能单独确认延迟。
- 缺失证据仍可取得时设 `verdict=revise`；实例记录、历史快照或影响范围不可得时设 `verdict=pending_only`，并把 failure boundary 精确写到缺失证据。

## Pass 3: Causal-Chain Review
- 判断多个“原因”是真正并列，还是一条递进链路。
- 若是“源头事实 -> 传导机制 -> 最终展示/影响”，必须折叠成一条主因链路；不要写成 `原因1/原因2/原因3` 三个独立原因。
- 下游展示、状态透传、核查表文案、ADS/DWD 覆盖、字段赋值只说明传导或影响；除非它们本身就是首个异常层级，不能升级为独立根因。
- 只有多个独立业务事实分别能单独解释用户异常时，才允许多个并列原因。
- 如果把源头事实和传导机制拆开说明，必须显式写清“这是一条传导链路，不是两个并列原因”。
- 若早期假设已被对象值推翻，必须从原因候选和最终答案中删除，但在结构化台账中保持 `disposition=refuted` 及排除证据，不得改回 `pending`。

## Pass 4: Final-Output Contract Pass
- 套用 [output.md](output.md) 的开发人员版或运营产品版。
- 检查是否结论先行，是否按受众选择输出结构。
- 开发人员版必须保留对象值、查数表/分区、对象键、关键字段值、代码路径和行号。
- 运营产品版必须把递进链路合并成“怎么发生的”，正文不堆 SQL、字段名、表名、代码路径和行号。
- 删除排查过程残留：补充核验、阶段性判断、早期假设、被反证方向、未核验页面/操作猜测。
- `pending` 必须写清 failure boundary 和下一步最小验证；不能只写“待确认”。
- `pending` 的下一步必须指向当前因果链的最小缺口，例如源表存在性、分区快照、门店/物料映射键、join/filter 断点或具体上游对象值；若只写“重跑/回放整条链路/多个中间层”而没有先说明这些最小缺口已被阻断，标 `revise`。

## Verdict
- `pass`：可以按 `输出阶段` 直接发出。
- `revise`：答案方向可用，但必须先重写收口、折叠链路或补证据边界。
- `pending_only`：证据不足，不能 confirmed，只能输出待确认结论。
- `block`：存在无对象值/无代码证据却 confirmed、漏强制查数、字段链路当根因、并列原因其实是传导链路等硬错误。

## 输出方式
- 对内部审计，简短列出：`verdict`、`blockers`、`warnings`、`rewrite_instruction`。
- 把内部审计单独落为 review phase artifact，并由
  `uv run caseagent evidence advance --to output` 机械校验所有必填槽；模型写出的
  `verdict=pass` 不能替代该程序结果。
- 进入 output 后还必须执行 `uv run caseagent evidence check-final`；退出码非 0
  或 `close_allowed=false` 时禁止发送 confirmed。
- 对用户最终回复，不输出审计过程；只有 `verdict=pass` 后，才按 `输出阶段` 重写后的答案发出。

推荐内部格式：

```markdown
verdict: revise
blockers:
- 并列原因其实是“源头事实 -> 传导机制 -> 最终展示”的递进链路。
warnings:
- 代码证据缺行号。
rewrite_instruction:
- 改成一条主因链路，保留对象值、表/分区和代码行号；删除补充核验段。
```

## 禁止事项
- 不重新跑完整归因来覆盖已有排查；只审计当前证据是否足以支撑当前答案。
- 不把 `输出阶段` 当可选美化步骤；它是最终合同。
- 不解释“已读 output skill 但没按它收口”；发现未落实时必须重写。
- 不为了保留排查辛苦而把每个中间节点拆成原因。
