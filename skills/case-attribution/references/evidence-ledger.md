# 证据台账运行协议

本协议只说明如何调用机器门禁。证据槽和机制动作的事实源是
`evidence_mechanisms.json`；不要在自然语言里维护第二份台账。

- [初始化与选动作](#1-初始化与选动作)
- [写入一个证据槽](#2-写入一个证据槽)
- [分离调查、挑战、草稿和审核](#3-分离调查挑战草稿和审核)
- [最终程序门禁](#4-最终程序门禁)

## 1. 初始化与选动作

路由完成后创建一次台账，已存在时不得覆盖：

```bash
uv run caseagent evidence init \
  --ledger .local/artifacts/<case_id>/evidence_ledger.json \
  --case-id <case_id> --route-id <route_id> \
  --business-dates <YYYYMMDD,YYYYMMDD> \
  --store <门店键> --material <物料键> --symptom <用户现象>
```

每个动作前运行：

```bash
uv run caseagent evidence status \
  --ledger .local/artifacts/<case_id>/evidence_ledger.json --compact
```

默认输出严格只包含 `open_slots`、`allowed_next_actions`、`errors`；所有变更命令也返回同样的紧凑结构。仅人工排障时显式加 `--full-output` 查看完整台账，agent 不得把完整台账重复加载进上下文。

只执行 `allowed_next_actions` 中的动作，并只填一个 `open_slot`。同时开放多个互不依赖的查询动作时，一次生成各自 SQL 文件，在同一工具调用内按依赖顺序串行执行，并在相邻查询之间重新运行 `status --compact`；每次查询仍生成独立 artifact、只填一个槽。台账会从 case 现象和每次写入的 observation 自动匹配机制；若外部状态或代码信号尚未写入任何槽，可显式提前激活：

```bash
uv run caseagent evidence activate \
  --ledger .local/artifacts/<case_id>/evidence_ledger.json \
  --trigger-text "<原始状态文案或代码信号>"
```

例如写入“BOM物料集下的其他物料开货”后，无需依赖模型记住调用 activate。台账先只允许 `discover_group_members`；模型根据本地代码生成受限对象 SQL，在一次查询内定位策略实际组键并返回完整候选组，确认后再开放比较前后排名和追需求承接对象。不要绕过这三个动作重新全仓规划。

`route_id=ops_open_goods` 在初始化时会直接激活运营硬门禁，不依赖后续自然语言判断。订货推荐统一为 `T+2` 准备，因此台账中最晚的问题业务日为结果日 `T`，推荐/开货决策主证据日为 `T-2`。台账新增 `ops_check_result`、`ops_inventory_flow`、`ops_inventory_count_detail` 三个槽；三个槽的 SQL 都必须在日期条件中显式覆盖 `T-2..T`，并使用独立查询 artifact。`ops_check_result` 只接受 `argo_2.dwd_algo_seal_stock_all_index_df`，其 artifact 必须包含 `order_data=T-2` 的对象行，并同时返回运营推荐量、中台推荐量、算法推荐量和实际订货量；`ops_inventory_flow` 只接受注册表允许的库存流水表；`ops_inventory_count_detail` 只接受 `udi.ods_chain_scm_inventory_count_details_df` 门店盘点原始明细。只把 T-2 写进 SQL 但结果没有对应决策证据、用其他核查表代替、漏查盘点明细，均不能填槽。只查 `T`、`T-1..T` 或仅在注释写 `T-2` 会在数据库执行前被拒绝。查询受阻时必须逐槽记录 `blocked + failure_boundary`，只能输出待确认/阻断结论；任一槽仍为 `open` 时不得进入最终输出。

`route_id=consumables_strategy`，或原始现象、对象查询结果、已记录观察确认目标物料为消耗品时，台账会激活 `consumables_inventory_count_detail`。该槽只能由读取 `udi.ods_chain_scm_inventory_count_details_df` 的独立对象查询确认；查询必须绑定目标门店、物料、分区和 `LIMIT`。查询受阻时记录 `blocked + failure_boundary`，不能跳过后收口。

## 2. 写入一个证据槽

对象查询必须通过 `caseagent query` 的 evidence 参数自动落查询产物和台账；一次查询不能填写多个槽，查询产物不能复用或覆盖。具体命令见 `查数阶段/SKILL.md`。

代码、用户提供对象值或明确失败边界用 `record` 写入。`confirmed` 必须引用独立 artifact；动作、证据类型与槽位不匹配时程序会拒绝：

```bash
uv run caseagent evidence record \
  --ledger .local/artifacts/<case_id>/evidence_ledger.json \
  --slot code_mechanism --status confirmed \
  --action-id verify_code_mechanism --evidence-kind code \
  --artifact-ref <代码证据artifact> --observation "<代码如何消费触发事实>"
```

确认 `root_trigger_fact` 时必须在受限查询命令上同时填写结构化变化量，且前后值不能相同：

```bash
uv run caseagent query \
  --sql-file <root-change-query.sql> --format table \
  --evidence-ledger .local/artifacts/<case_id>/evidence_ledger.json \
  --evidence-slot root_trigger_fact --action-id trace_upstream_change \
  --evidence-output <new-root-query-artifact.json> \
  --evidence-observation "<什么事实发生变化>" \
  --fact-kind <business_change|configuration_change|source_data_change|operational_action> \
  --changed-object "<发生变化的业务对象或配置>" \
  --before-value "<正常期值>" --after-value "<异常期值>"
```

空值、0、状态异常、被过滤、未进入、未产出、映射失败、任务延迟和预测缺失均不能填成已确认根因。必须继续找到导致该结果的上游变化事实。

## 3. 分离调查、挑战、草稿和审核

每个阶段先落独立 JSON artifact，再按顺序推进：

```bash
uv run caseagent evidence advance \
  --ledger <ledger> --to challenge \
  --artifact-ref <investigation-artifact> --summary "<只写调查事实摘要>"
```

推进后为当前阶段导出一个不可覆盖的上下文包，并在 fresh/ephemeral 会话启动前校验：

```bash
uv run caseagent phase-context export \
  --ledger <ledger> --phase <challenge|draft|review|output> \
  --output <phase-and-revision-specific-packet.json>
uv run caseagent phase-context validate \
  --ledger <ledger> --phase <phase> --packet <packet.json>
```

- `challenge` 只登记竞争解释的 `selected/refuted/pending`；前两者必须有证据引用，`pending` 必须有具体 gap。
- `draft` 只用冻结事实组装草稿，不查数、不改证据。
- `review` 只做反向审核，不补造事实。
- review 仅要求改写、折叠原因或调整表达且没有新增对象事实时，执行不带 `--reset-slot` 的 `reopen --reason <原因>`：程序只退回 draft，不增加 evidence revision，保留 investigation、challenge 和已审计假设。
- 确实需要补查或替换对象证据时，必须显式执行 `reopen --reason <原因> --reset-slot <需重查槽>`：程序才回到 investigation 并递增 revision。只重开该槽、注册表声明的依赖槽、引用这些证据的假设及下游阶段产物；无关证据槽和无关假设继续复用。重开 `actual_group_members` 会级联失效排名与需求承接两个下游槽。

阶段推进始终是 `investigation -> challenge -> draft -> review -> output`，不能跳级。`review -> output` 还必须提供 `--conclusion-status confirmed|pending|blocked`；待确认或阻断结论同时提供非空 `--failure-boundary`。

challenge 中用以下命令逐项登记竞争解释；不得用一段综合摘要代替结构化处置：

```bash
uv run caseagent evidence hypothesis \
  --ledger <ledger> --candidate "<替代解释>" \
  --disposition <selected|refuted|pending> \
  [--evidence-ref <区分性证据artifact>] [--gap "<尚缺的最小证据>"]
```

## 4. 最终程序门禁

对外输出前必须成功执行：

```bash
uv run caseagent evidence check-final \
  --ledger .local/artifacts/<case_id>/evidence_ledger.json
```

退出码非 0、`close_allowed=false`、存在 `stop_blockers` 或还有允许动作时均禁止输出 confirmed。自然语言 `verdict=pass` 不能覆盖程序结果；批量 loop 的宿主还会重新读取台账并独立计算一次门禁。
