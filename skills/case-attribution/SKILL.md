---
name: case-attribution
description: HDL 进销存供应链 case 的统一归因能力。用于解释门店物料缺货、过期、积压、推荐、订货、库存、盘点、收货、预测、BOM、状态或展示异常；负责首轮固定查询、同一 case 追问调查、证据审计与中文结论输出。
---

# HDL Case 归因

本 skill 是归因链路唯一入口。`case_run.json` 是当前 case 的会话主记忆，
`followups/turn-XXXX/evidence_ledger.json` 是单轮追问调查 artifact。运行时代码和
固定 SQL 统一位于 `src/caseagent/attribution/`，通过 `uv run caseagent` 调用。

## 首轮查数前快速通道

新 case 在固定 SQL 完成前只执行以下动作，顺序不可调整：

1. 仅从用户原文提取日期、门店名称/`shop_id`、物料编码和路由语义；
2. 运行本地确定性 `profile` 生成并校验 profile；
3. 立即运行 `dispatch`，由其创建 manifest 并执行固定 SQL。

固定 SQL 完成前禁止读取 `references/`、`SOUL.md`、`knowledge/metric_links/`、
`knowledge/docs/`、`knowledge/table_schema/`、`knowledge/code/`、代码位置索引或历史 case
目录；也禁止为了理解业务先搜索字段、表名、任务名或模块。SQL 所需关键字只允许来自
用户原文和 profile：问题日、门店名称/`shop_id`、物料编码、case 类型与日期角色。
不得先用 `--prepare-only` 拆开 dispatch 和 run；正常新 case 直接执行：

```bash
uv run caseagent dispatch \
  --case-profile "<case_profile.json>" \
  --output-root .local/artifacts
```

该命令返回后才进入“首轮结果分析”，读取事实包、首轮 reference 和当前 case 命中的
本地业务资料。若当前 manifest 被分类为 `initial_resume`，先直接执行
`uv run caseagent case run --manifest "<run_dir>/case_run.json"` 完成仍 pending 的固定
查询，再加载首轮 reference。

## 查数前的日期与路由判定

以下判断只依赖用户原文和本地确定性语义器，发生在任何 reference 加载之前，首轮和
追问必须共用：

- 用户只写月日（如 `7.16`、`7月16日`）时，默认使用该条 case 消息发出时间所在
  年份，不因缺少年份中断或反问；用户明确写出年份时以原文为准。连续日期跨越
  12 月到 1 月时按时间顺序进位到下一年。疑似数量且紧跟公斤、件、箱等单位的
  小数不得误识别为日期。
- 用户描述实际缺货、过期或积压发生日时，该日是经营结果日 `T`；推荐/订货决策日是
  `T-2`，对照决策日默认是 `T-3`。
- 用户描述推荐、跑数、核查、策略或状态异常日时，该日是决策日；结果日是该日
  `T+2`。同时给出正常日和异常日时，两日都是决策日，异常日是
  `primary_date/decision_date`，正常日是 `comparison_decision_date`。
- “不给推荐”“推荐为 0”“推荐状态变化”只说明推荐链路异常，不等于门店真实缺货。
  没有库存耗尽、现场无货、销售缺货等实际缺货事实时，禁止使用
  `case_type=shortage` 或 `route_id=ops_shortage`。
- 首轮与追问共用路由映射：追问主路由 `ordinary_replenishment` 在首轮固定执行器中
  确定性映射为 `case_type=unsupported`、`route_id=unsupported`、
  `case_family=recommendation_anomaly`；只有实际缺货事实才映射到
  `ops_shortage`。

先让本地确定性语义器生成 profile 草稿，再校验、dispatch；不得凭印象手写日期角色
或把推荐异常改判为缺货：

```bash
uv run caseagent profile \
  --prompt "<用户原文>" \
  --output "<case_profile.json>"
uv run caseagent profile --profile "<case_profile.json>"
```

## 先判断本轮类型

1. 没有当前 manifest：建立临时 case profile，校验后 dispatch。
2. 已有当前 manifest：先执行 `classify-turn`。
3. `initial_resume` 继续首轮；`new_case` 重新建立 profile；`followup` 复用当前
   manifest 并创建新的 evidence ledger。
4. 不搜索或复用其他历史 case 目录，不手写或直接修改 manifest。

```bash
uv run caseagent dispatch --case-profile "<case_profile.json>" --output-root .local/artifacts
uv run caseagent case classify-turn \
  --manifest "<run_dir>/case_run.json" \
  --user-instruction "<用户本轮原文>"
```

## 首轮归因

固定 SQL 执行完成后，读取并执行
[initial-workflow.md](references/initial-workflow.md)，再结合真实查询结果分析。

- 所有 case（包括 `unsupported`）固定执行四条公共查询。
- 经校验的 `case_type=shortage` 固定增加缺货归因主表查询。
- 固定 SQL 不改写；失败、零行或超时后不诊断、不 fallback、不动态补查。
- 写入真实查询行对应的 `key_data_summary`，再执行 `record-analysis` 和 `check`。
- 只有 `final_status=ready_confirmed` 才能确认；其他状态给待确认结论和阻断边界。
  对外不能停在“目前缺少 XXX”；必须接着写“下一轮我可以查找/核验 XXX，从而
  判断 YYY”。CaseAgent 能通过追问调查完成的动作不得写成泛化的人工验证建议；
  只有确需线下信息、额外权限或外部系统变更时才说明人工配合项。

拿到固定查询结果后，如分析需要业务规则或运行细节，再读
[initial-operations.md](references/initial-operations.md)。首轮不得加载追问调查参考。

## 同一 case 的追问

```bash
uv run caseagent case start-v1-followup \
  --manifest "<run_dir>/case_run.json" \
  --user-instruction "<用户本轮原文>"
```

随后读取并执行 [followup-workflow.md](references/followup-workflow.md)。追问保持以下
阶段顺序，但这些是一个 skill 内的工作阶段，不是独立 skill：

1. 路由与调查计划；
2. 对象级只读查数；
3. 代码追溯与竞争假设；
4. challenge；
5. 结论编排；
6. 独立 review；
7. 对外输出。

按需加载以下参考，不整包读取：

- 路由：[investigation-routing.md](references/investigation-routing.md)
- 查数：[investigation-query.md](references/investigation-query.md)
- 代码追溯：[investigation-trace.md](references/investigation-trace.md)
- 证据台账：[evidence-ledger.md](references/evidence-ledger.md)
- 草稿：[draft.md](references/draft.md)
- 独立质量门禁：[review.md](references/review.md)
- 输出：[output.md](references/output.md)

追问不得调用已停用的 `request-followup-query` 或 `run-followup-queries`。

## 资料加载边界

本节只适用于固定 SQL 已完成后的文本分析与代码追溯；不得用于首轮查数前准备。

- 有明确异常表：先看 `knowledge/code/<table>.sql`，再看直接上游。
- 按任务名召回：先查 `knowledge/manifests/code_position_index.jsonl`。
- 有具体指标/字段：读 `knowledge/metric_links/<field>.md`。
- 不确定模块：先读 `knowledge/docs/modules/index.json`，再读命中的模块文档。
- 表字段、分区和口径：查 `knowledge/table_schema/`，但表结构不作为根因证据。
- 开货、订货、缺货、过期、积压、盘点、收货、库存流水、BOM 或损耗率：
  读 [ops-playbook.md](references/ops-playbook.md)。
- 专项链路只读取 [specialized-gates.md](references/specialized-gates.md) 的命中小节。

## 最终硬门槛

- 根因必须闭合“异常前后对象变化 → 业务/系统机制 → 最终影响”。
- `confirmed` 同时需要对象级事实和可核验代码证据；字段赋值、空值、0、状态异常、
  过滤、透传或任务延迟默认只是追溯节点。
- 最多 3 条原因；同一“源头事实 → 传导机制 → 最终展示”折叠为一条。
- review 必须与编排阶段分开；review 未放行或 `check-final` 失败时不能输出 confirmed。
- 对外按 `SOUL.md`：先结论、再证据、再影响；默认中文。
