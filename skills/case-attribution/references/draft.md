# 结论编排：草稿

## 目标
- 把 `route_plan`、`query_result`/`failure_boundary`、代码追溯候选和用户已给对象值，组装成可被 `review 阶段` 审计的内部原因草稿。
- 把“源头事实 -> 传导机制 -> 最终展示/影响”折叠成业务原因链路，避免把中间节点误写成多个并列原因。
- 显式标注每条原因的 `confirmed/pending`、对象证据、代码证据、链路角色、竞争假设台账和缺口。

## 职责边界
- 草稿模式只做草稿组装、证据状态判定、链路折叠和缺口表达。
- 不运行 `caseagent query`，不写 SQL，不读取新的大范围代码，不新增未由 trace 支撑的根因方向。
- 只在台账 `phase=draft` 的 fresh/ephemeral 上下文中执行；启动前必须验证 draft context packet。调查证据在本阶段不可写，不能用更流畅的叙述覆盖台账事实。
- 若发现缺对象值、缺代码触发机制或 query/trace 未执行，返回对应 `pending` 草稿或要求回到 `查数阶段`/`追溯阶段` 补证据。
- 草稿模式不写最终对外答案；最终是否可发由 `review 阶段` 决定。

## 输入
- 用户原 case：日期、门店、物料、异常字段、异常值、期望值、用户线索和受众。
- `route_plan`：case 类型、首查层级、必读资料、目标对象、目标表、`query_need`、`trace_need`、回退条件。
- `query_result` 或 `failure_boundary`：表、分区、对象键、关键字段值、行数、查数失败边界。
- `trace_candidates`：异常首次出现层级、代码路径/行号或最小代码片段、字段赋值/过滤/join/CASE/公式/状态覆盖机制，以及结构化 `competing_hypotheses`（每项包含 `candidate / disposition / evidence / gap`）。
- 用户已给的可核验对象值和对照值。

## 草拟步骤
1. 用 `uv run caseagent phase-context validate --phase draft` 校验当前上下文包，
   再检查前置产物是否齐全：必须有 `route_plan`；对象键齐全时必须有
   `query_result` 或明确 `failure_boundary`；必须有 `trace_candidates` 或明确
   trace 阻断原因。
2. 原样携带 trace 的结构化 `competing_hypotheses` 台账；被反证方向保留为 `disposition=refuted` 及其区分性证据，但不得继续作为 `business_reason` 或写入最终答案。不得无证据删除、改写 disposition 或新造竞争方向。
3. 识别每个发现的角色：源头事实、传导机制、最终展示/影响、独立根因、待确认缺口。
4. 折叠同一条递进链路：同一“源头事实 -> 传导机制 -> 最终展示/影响”只能生成一条 `cause_draft`，不能拆成多个并列原因。
5. 判断证据状态：
   - `confirmed`：同时具备对象事实和解释触发机制的 `knowledge/code/` 代码证据，且所有仍能完整解释用户现象或改变根因分支的竞争假设均已形成有证据的 `selected/refuted`；不得存在这类 `pending` 假设。
   - `pending`：缺对象查数、缺精确对象键、缺触发代码、只有字段链路/模块文档/表结构/benchmark/gold answer/通用代码机制，或对象键齐全但查数未执行/失败。
6. 用业务语言写 `business_reason`；字段名、表名、CTE、变量名只放在证据里，不作为原因标题。
7. 可进入 `business_reason` 的原因候选最多 2 个方向、最终原因最多 3 条；不足不凑数。结构化 `competing_hypotheses` 台账必须保留全部已登记候选，不计入这两个数量上限。
8. 把草稿单独落为 draft phase artifact，再通过台账 `advance --to review` 冻结；不能把最终回答文本兼作 draft artifact。

## 内部输出格式

```markdown
cause_draft:
- status: <confirmed | pending>
  route_identity: <route_id + 证明对象属于该链路的结果表/代码入口>
  business_reason: <业务语言原因>
  object_evidence: <表/分区/对象键/关键字段值，或用户提供对象值>
  object_scope: <业务时间 + 门店键 + 菜品/单物料/替换物料组/订单任务粒度>
  time_alignment: <业务日、分区、运行快照和源事件时间如何对应>
  code_evidence: <knowledge/code/path.sql:line 或最小代码片段>
  upstream_source: <触发首次异常的源事实、配置或业务动作>
  chain_role: <独立根因 | 源头事实 -> 传导机制 -> 最终影响>
  competing_hypotheses:
  - candidate: <竞争机制>
    disposition: <selected | refuted | pending>
    evidence: <区分性对象值/代码证据；无则写无>
    gap: <无 | 具体 failure boundary>
  failure_boundary: <无 | 缺哪个对象值/代码点/查数步骤/分区/权限>
  output_audience: <developer | ops_product>
```

## 状态判定细则
- 对象键齐全但未执行或未成功执行 `uv run caseagent query` 时，只能 `pending`，并在 `failure_boundary` 写清未查或失败环节。
- 只有用户提供对象值时，可以作为对象证据，但必须在 `object_evidence` 标明“对象值来自用户提供”；是否 `confirmed` 还取决于是否有触发机制代码证据。
- 只有代码里的字段赋值、状态赋值、过滤条件或透传节点时，只能作为传导机制；缺少源头业务事实时标 `pending`。
- `root_trigger_fact` 没有结构化的变化对象、正常期值和异常期值，或前后值相同，只能 `pending`；不得用“源数据变化/配置变化”标签代替真实 delta。
- `competing_hypotheses` 中的 `selected` 必须与 `business_reason` 一致并有对象值和代码证据；`refuted` 必须附能区分该方向的证据；`pending` 必须附具体 gap。任何仍能完整解释现象或改变根因分支的 `pending` 存在时，该条 `cause_draft` 只能标 `pending`。
- trace 输出了竞争假设但草稿未原样携带、缺 disposition/evidence/gap，或把 `pending` 静默删除时，停止草拟并要求回到 trace 补齐，不能自行标 `confirmed`。
- 所有 `side_chain` / `consumer_chain` 必须在 `route_identity` 写明显式结果对象或实际消费入口；只因关键词命中、但对象是否属于二补、沽清、KPAD、鲜切肉、勤益、后端、监控或运营专项未闭合时标 `pending` 并回退路由核验。
- 跨层对象值的业务日期、分区快照、单位或计算粒度不一致时，不得组装成一条 confirmed 因果链；在 `time_alignment` 或 `object_scope` 写清最小缺口。
- 下游展示、状态文案、核查表覆盖、ADS/DWD 透传默认是影响或传导；除非它们就是首次异常层级且对象值闭合，否则不能写成独立根因。
- 多个独立业务事实分别能单独解释异常时，才允许多条并列 `cause_draft`。

## 禁止事项
- 不把 `route_plan`、字段链路、模块文档、表结构、benchmark、gold answer 或标准答案包装成根因。
- 不凭空新增 trace 未覆盖的业务原因。
- 不在 trace -> draft 之间丢弃、合并或静默改写竞争假设台账。
- 不把一个递进链路拆成多条并列原因。
- 草稿模式不输出长 SQL、完整代码片段或最终用户话术。
- 不把页面筛选、用户操作、展示口径猜测写入草稿，除非已有对象值或代码证据闭合。
