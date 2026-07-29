# AGENTS.md

## 项目定位
- 这是针对指定大项目的供应链 case 归因分析仓库；目标是解释“为什么会这样”，不是泛化功能开发。
- 当前分析对象是 HDL 进销存项目；排查时优先围绕进销存供应链链路理解业务含义。
- HDL 项目代码已经下载到 `knowledge/` 下；优先读取本地素材，不要默认触发外部抓码或重新初始化。
- `knowledge/` 保存被分析大项目的材料：`code/` 是 DataWorks SQL/Python 任务，`docs/modules/` 是业务模块说明，`table_schema/` 是表结构元数据。
- `knowledge/manifests/code_position_index.jsonl` 是代码位置索引；归因召回任务文件时优先用它定位 `task`、`path`、文件类型和内容重复组。
- `knowledge/manifests/knowledge_distillation_index.json` 是外部知识蒸馏覆盖清单；只用于维护时检查源知识变化和本地落点，单次 case 不整份加载。
- `skills/dataworks-code-sync/SKILL.md` 是 DataWorks 代码素材维护入口；默认每日增量检查、周日全量校验，定期同步只读取发布态代码并更新代码位置索引。
- `knowledge/metric_links/` 保存指标/字段链路 Markdown，作为被分析项目素材的一部分；文件按字段名扁平命名为 `<field>.md`，如 `cutoff_flag.md`。
- 对外解释风格按 `SOUL.md`：先讲结论、再讲证据、再讲影响；字段名只能作为证据入口，不能替代业务原因。
- 本仓库处理过程说明和最终结果默认使用中文。

## 高价值入口
- 唯一归因 skill 为 `skills/case-attribution/SKILL.md`。首轮固定查询、追问调查、
  结论编排和 review 是该 skill 的内部阶段；首轮不得加载追问阶段 references。
- 可执行归因代码与固定 SQL 集中在 `src/caseagent/attribution/`，统一通过
  `uv run caseagent` 调用；不要从 skill 目录新增阶段脚本。
- 每个新 case 必须先由 `dispatch_case.py` 按业务对象、UTC 微秒时间戳和 UUID 分配唯一 `case_id`，再由 `case_workflow.py prepare` 创建 `.local/artifacts/<case_id>/case_run.json` 并由 `run` 执行模板查数。该 manifest 是当前 case 的唯一记忆文件；不得复用历史 case 目录，模型不得手写或直接修改 manifest。
- case 日期只写月日（如 `7.16`、`7月16日`）时，默认补为该条消息发出时间所在年份，不得仅因缺少年份追问用户；原文有年份时以原文为准，连续日期跨越 12 月到 1 月时按时间顺序进位。紧跟公斤、件、箱等数量单位的小数不得当作日期。
- 每个 case（包括 `unsupported`）首次单次归因固定执行库存流水 `inventory_flow.sql`、原始盘点 `inventory_count.sql`、按算法数据粒度的 `recommend_order_detail.sql` 和按门店物料粒度的 `recommend_order_rollup.sql`，共四条公共模板；经校验的 `case_type=shortage` 由 catalog 确定性增加 `sellout_attribution.sql` 查询 `argo_2.dwd_jxc_store_material_sellout_attribution_main_df`，形成缺货五查。按 case 替换日期、门店和物料参数，两条推荐查询使用问题日 `T-2` 作为 `order_date`，缺货归因主表使用问题结果日 `T` 作为 `ds/adb_time`，结果统一 `LIMIT 20`。不得跳过四条公共查询；缺少问题日、门店名称/`shop_id` 或物料编码时必须先补齐 profile。首次归因禁止执行诊断、fallback、模型条件选查或动态补查 SQL，也禁止 Codex 重写固定 SQL。
- 固定 SQL 报错、零行或超时时记录真实执行产物后直接进入初步分析；只能给待确认结论并说明查询阻断边界，首轮不再重查。对外同时说明“下一轮我可以继续查什么，以及查到后能把结论具体到什么程度”；CaseAgent 能执行的调查不得笼统转交人工，只有确需线下信息、额外权限或外部系统变更时才写人工配合项。
- 初步归因必须写推荐履约、库存流水、原始盘点三组公共 `key_data_summary`，缺货 case 在最前增加缺货归因基线组；每个展示值引用并匹配本次真实查询行。缺货主表的 `reason/sub_reason` 只用于分流，不能直接作为确认根因。回复前运行 `case_workflow.py check`。只有 `check` 后 `initial_attribution_completed=true` 且 `final_status=ready_confirmed` 才允许确认结论；`not_ready` 或 `ready_pending` 必须输出待确认结论和查询阻断边界。
- 当前会话已有 manifest 时，先运行 `uv run caseagent case classify-turn`。
  `initial_resume` 继续首轮；`new_case` 重新 dispatch；`followup` 复用当前 case，
  执行 `start-v1-followup` 后按 router/query/trace/challenge/draft/review/output
  顺序运行统一 skill 的内部阶段；不得调用 `request-followup-query` 或
  `run-followup-queries`。
- 每轮 `followups/turn-XXXX/evidence_ledger.json` 是该轮调查 artifact，并由
  `case_run.json` 当前 turn 引用；`case_run.json` 始终是会话主记忆。最终 output
  通过 `complete-v1-followup` 经 `check-final` 门禁后回写 turn。
- 有明确异常表时，先看该表在 `knowledge/code/<table>.sql` 的产出逻辑，再看直接上游；不要第一步就全仓字段搜索。
- 需要按任务名召回代码时，先查 `knowledge/manifests/code_position_index.jsonl`，再读取对应 `path`。
- 有具体指标/字段时，直接查 `knowledge/metric_links/<field>.md`；这些文件给排查边界和关键任务顺序，但不能替代代码证据。
- 不确定业务模块时，先读 `knowledge/docs/modules/index.json`，用 `aliases`、`trace_entries`、`core_outputs` 收敛范围，再读对应模块 Markdown。
- 表字段含义、分区、口径先查 `knowledge/table_schema/`；表结构只辅助理解，不能作为根因证据。

## 飞书文档硬路由（新会话优先）
- 输入含飞书 Wiki/Doc 链接（`https://...feishu.cn/wiki/<token>` / `/wiki/<token>` / `https://haidilao.feishu.cn/wiki/HNnFwekApitrHSk38RycnAfpnFd`）或单独 token 时，**新会话必须直接命中飞书读取路径，不允许直接普通回复。**
- 新会话只要命中上述条件，即便消息只有链接/token，不出现“请/帮我”等动词，也必须先读文档再回。
- 只要出现 feishu 链接加 “能读吗/可读吗/能打开吗/能读取吗/读取一下/总结一下/不用token” 任意词，就必须走读取 skill。
- 仅有链接或 token 本身也属于强制命中，不能回退普通对话。
- 统一入口：`uv run caseagent feishu --prefer-app --short "<link或token>"`。
- 成功短查询直接输出 `可读`（不附长摘要）。
- 需要正文时返回 `--metadata` 或 `--output` 的完整内容；失败输出 `不可读` 与修复动作（公开分享/确认应用账号权限/切换可见账号）。
- 默认优先来源为应用凭据 `config/feishu_reader.yaml`，再回退到用户 token。

## 归因规则

- 单次归因目标为 3 分钟内；证据不足时给“待确认结论”，但要包含最可能原因、对象值证据，以及下一轮 CaseAgent 可执行的调查动作和该动作能判定的更具体结论。不要用“目前缺少 XXX”作为收尾。
- 根因必须能落到可核验代码证据：文件路径、行号、最小相关代码片段。
- RAG、模块文档、字段链路、表结构只能用于定范围和解释口径；最终原因仍要由代码或对象级只读查数闭环。
- 命中字段赋值、状态赋值、过滤条件或透传节点时，只能当追溯节点；若上游来源或对象值未闭合，结论写“待确认”。
- 空值、0、状态异常、被过滤、未进入、未产出、映射失败、任务延迟、预测缺失默认都只是首次异常或传导结果；必须继续找到异常前后发生变化的业务对象、配置、源数据或运营动作。没有该变化事实时不得确认根因。
- 所有订货推荐均为 `T+2` 准备：用户反馈 `T` 日缺货或过期时，两条固定推荐/核查/订单查询的 `order_date` 使用 `T-2`；缺货归因主表使用结果日 `T`。首次归因中，固定查询集合之外的效期、耗减、FIFO 等若无法由现有证据闭合，只能列为待确认方向，不生成 SQL；仅当用户后续明确要求核查该方向时，才允许走 follow-up SQL 通道。
- 过期 case 的实际扣减统一按同店同料、同效期截止窗口和同基本单位计算为“销售 + 有效领用 + 已完成废弃”，不得只取销售。数量守恒窗口必须从目标批次实际到店时点开始，不得从生产日或自然日零点起算；截止后处置本次过期的废弃不得重复计入截止前扣减。
- 用数量守恒确认 FIFO 前，必须查明目标批次到店时排在其前面的旧批次数量。仅当目标批次在窗口内持续可用、到期仍有独立对象证据证明过期剩余，且“到店后有效扣减 >= 前序旧批次数量 + 目标批次数量”时，才可确认未正确执行 FIFO。缺少前序旧批次数量、批次无法连接或耗减未达到该阈值时只能待确认；不得把总耗减直接与目标批次数量、到期量或到期日总库存比较。若有批次级流水直接证明更新批次已被消耗而目标批次仍有剩余，也可确认 FIFO 未执行。
- 原始盘点必须独立查询 `udi.ods_chain_scm_inventory_count_details_df`，不得用核查表、理论库存或库存流水代替。
- 最多输出 3 条原因，不足不凑数；若多个发现属于同一条“源头事实 -> 传导机制 -> 最终展示/影响”，必须按 review verdict 折叠为一条主因链路。
- 原因标题和原因描述用业务语言，避免出现 SQL 列名、内部变量名和临时集合名。
- 如果需要落盘临时追溯产物，用 `.local/artifacts/`；不要自动清理历史产物。

## Loop 验证规则
- 效率优化默认使用 `benchmarks/loop_efficiency_before_after.csv` 与独立 answers 文件做 targeted A/B；strict regression 必须另用已完成对象一致性审计和盲测基线认证的独立 case/answers 文件，两组 case_id 不得重叠。`benchmarks/supply_chain_probe_cases*.csv` 当前只是候选 probe，未验收前不得用于 `--apply`。
- 缺少 `before_after_effect.json`、`speed_gate.json`，run 尚未完成，或 regression 尚未认证/已标记 `invalid-for-certification` 时，只能写 `baseline-only` / `待复测`，不能把单次回答、旧版 replay 或运行中快照表述为已验证收益。

## 命令
- Python 版本：`.python-version` 和 `pyproject.toml` 要求 Python 3.12。
- 安装依赖：`uv sync --group dev`。
- 全量测试：`uv run pytest`。
- 单测文件：`uv run pytest tests/test_name.py`；单个用例：`uv run pytest tests/test_name.py::test_case`。
- 当前没有配置专门的 lint、format、typecheck、CI workflow；不要臆造命令。
- Skill 校验：对 `skills/case-attribution`、`skills/dataworks-code-sync`、
  `skills/feishu-doc-reader` 分别运行
  `/Users/zxt/.codex/skills/.system/skill-creator/scripts/quick_validate.py`。

## 数据与凭据
- `config/data_value_query.yaml`、`config/dataworks.yaml`、`config/kb.yaml` 是外部数据/知识库配置；不要在回复、日志或新文档中复述其中的凭据值。
- 只读查数用于核验 case 对象值；不要写入线上数据或修改 `knowledge/` 中作为分析对象的大项目代码，除非用户明确要求维护该素材。
- 只读查数必须限制分区，禁止全表扫描；查询分区表时必须显式加 `ds`、`SUBSTR(ds,1,8)` 或等价分区范围条件，必要时先查 `MAX_PT` 或候选分区后再按对象键收窄。
- 查数 SQL 必须同时尽量使用精确对象键（如门店编码、`shop_id`、`material_code`）和 `LIMIT`；不得为了排查方便省略分区条件。

## 工作树注意
- 这个仓库常见大批量素材变动或清理；遇到已有删除/修改不要回滚，除非用户明确要求。
- `README.md` 与本文件共同描述项目入口；命令仍以 `pyproject.toml`、`uv.lock` 和实际代码为准。
