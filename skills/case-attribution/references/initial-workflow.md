# 首轮固定查询归因

本 reference 只能在新 case 的固定 SQL 执行完成后加载。查数前的唯一入口是
`skills/case-attribution/SKILL.md` 的“首轮查数前快速通道”；不得为了执行 SQL 提前
读取本文、其他 reference、业务文档、指标链路、表结构或被分析项目代码。

任何路由的首次单次归因都执行四条公共固定查询；经校验的
`case_type=shortage` 由 catalog 确定性增加缺货归因主表查询。`case_run.json`
是当前 case 的会话主记忆；固定集合之外的专项查询、诊断、fallback 和动态补查在
首轮全部禁用。首轮通过 `check` 后，后续消息转入追问工作流。

## 必须执行

1. 核验新 case 已经由 `case-attribution` 调度器分配唯一 `case_id` 和 `run_dir`，不得手写稳定 case_id、复用历史目录或直接修改 `case_run.json`。不得因 route 为 `unsupported` 跳过 `prepare` 或 `run`；缺少问题日、门店名称/`shop_id` 或物料编码时必须在 profile 校验阶段报错。

2. 正常新 case 的 `dispatch` 已自动使用 manifest 执行固定查询。仅当本轮被确定性分类
   为 `initial_resume` 且 manifest 仍有 pending 固定步骤时，直接继续运行：

   ```bash
   uv run caseagent case run \
     --manifest "<run_dir>/case_run.json"
   ```

   首次归因固定执行以下四条公共查询，并在同一批次并行执行：

   - `src/caseagent/attribution/resources/sql/inventory_flow.sql`：库存流水；
   - `src/caseagent/attribution/resources/sql/inventory_count.sql`：原始盘点。
   - `src/caseagent/attribution/resources/sql/recommend_order_detail.sql`：按算法 `data_id` 聚合推荐、核查、订货、发货和收货；
   - `src/caseagent/attribution/resources/sql/recommend_order_rollup.sql`：按门店、客户、物料和单位聚合推荐、核查、订货、发货和收货。

   `case_type=shortage` 同批额外固定执行：

   - `src/caseagent/attribution/resources/sql/sellout_attribution.sql`：读取 `argo_2.dwd_jxc_store_material_sellout_attribution_main_df`，核验结果日的物料/替换组缺货口径及归因分流。

   参数由 case profile 生成并安全替换：

   - `start_date`、`end_date`：围绕问题日生成的受限日期窗口；
   - `flow_store_filter`：库存流水使用的精确门店条件，优先由 `shop_id` 生成；
   - `shop_filter`：原始盘点使用的精确门店条件，优先由 `shop_id` 生成；
   - `order_date`：两条推荐查询的异常决策日；经营结果 case 使用问题日 `T-2`，
     推荐/状态异常 case 使用用户明确的异常日；
   - `comparison_order_date`：异常决策日前的正常对照日；用户同时给出正常日和
     异常日时使用其正常日，否则默认取异常决策日前一天；
   - `issue_date`：缺货归因主表的 `ds/adb_time`，使用问题结果日 `T`；
   - `store_filter`：两条推荐查询使用的精确门店条件，优先由 `shop_id` 生成；
   - `attribution_store_filter`：缺货归因主表使用的精确门店条件，优先由 `shop_id` 生成 `pos_store_id` 条件；
   - `material_code`：物料编码。

   所有固定 SQL 都必须保留精确门店、物料和日期/分区条件，结果统一 `LIMIT 20`。`src/caseagent/attribution/resources/sql/` 中只保留四份公共模板和一份缺货专属模板。

3. 固定查询返回 0 行、报错或超时时：

   - 保留本次真实 attempt 产物；
   - 不自动执行分区、门店、日期诊断；
   - 不允许 Codex 重写或重试 SQL；
   - 后续分析必须保持 `status=pending`，并说明查询阻断边界；对外还要说明下一轮
     CaseAgent 可以继续核验的对象，以及该核验能把结论推进到什么程度。

4. 本 case 选中的固定查询完成后，读取 `fact_packet.md` 和 `analysis_request.json`：

   - 合并 `case_content` 与 `fixed_query_results`；
   - 按 `text_recall_request.candidate_refs` 召回当前 case 相关的本地资料；
   - 有具体字段先读 `knowledge/metric_links/<field>.md`；
   - 有明确结果表先读对应 `knowledge/code/<table>.sql`；
   - 候选仍不足时再查 `knowledge/docs/modules/index.json` 或 `knowledge/manifests/code_position_index.jsonl`。

   召回资料只用于确定业务口径、代码链路和解释可能原因，不能替代本次对象级查数证据。

5. Codex 根据 case、固定查数和召回资料直接写 `analysis.json`，使用
   `stage=preliminary`，最多输出 3 条原因。首轮不得读取追问阶段 references。
   分析还必须包含 `key_data_summary`：

   - `shortage_attribution`：仅缺货 case，覆盖缺货归因主表的物料/替换组缺货口径和归因分流；
   - `recommendation_fulfillment`：覆盖推荐明细和门店物料汇总；
   - `inventory_flow`：覆盖关键库存变更；
   - `inventory_count`：覆盖原始盘点。

   每组依次提供 `group_id`、全部 `sources`、最多 5 个 `items` 和 `failure_boundary`。每个 item 提供业务标签、来源 step、返回行下标和要展示的字段值；字段值必须与引用 artifact 的原始行完全一致。零行、失败或超时组不伪造 item，必须写阻断边界。

   每条原因包含：

   - `reason_type`：`operational_action` 或 `system_mechanism`；
   - 业务化 `title` 和 `business_explanation`；
   - 本次真实 `attempts/...json` 证据引用；
   - 系统机制原因对应的 `knowledge/code/` 路径、行号和最小代码片段。

   已确认原因必须闭合“异常前后对象变化 → 业务/系统机制 → 最终影响”；缺货归因主表的 `reason/sub_reason` 只是分类节点，不能单独确认根因。证据不足则使用 `status=pending` 并说明最可能原因、阻断边界和下一轮可执行调查。首次归因不得把下一步方向自动转成 SQL，但必须把它保留为同一 case 下一轮可由 CaseAgent 执行的调查承诺。

   `next_validation` 使用“下一轮我可以……”的主动句式，同时写明：

   - 要查找或核验的具体对象，例如同组候选物料、配置变更、操作日志或直接上游对象值；
   - 取得证据后能区分或确认的具体结论。

   对外回答不能以“目前缺少/尚未取得 XXX，所以不能确认”结束。可以说明首轮证据
   边界，但后面必须紧接 CaseAgent 的下一轮动作，例如：“首轮已把范围收敛到同组
   候选切换；下一轮我可以核验该组其他物料在两天的 BOM 优先级、开货资格和状态，
   从而确认是哪个物料或哪项配置变化触发了切换。”只有线下事实、额外权限或外部
   系统变更无法由 CaseAgent 查询时，才把对应部分写成人工配合项。

   ```bash
   uv run caseagent case record-analysis \
     --manifest "<run_dir>/case_run.json" \
     --analysis-file "<run_dir>/analysis.json"
   uv run caseagent case check \
     --manifest "<run_dir>/case_run.json"
   ```

   `check` 成功后才把首轮 turn 标为完成。`final_status=ready_confirmed` 才能输出确认结论；`not_ready` 或 `ready_pending` 只能输出待确认结论或查询错误边界。对外回答按“结论 → 关键数据 → 原因/证据 → 首轮收敛范围 → 下一轮我可以继续查什么及能确认什么”排列。端到端目标为 180 秒以内。

## 同一会话后续追问

先运行 `uv run caseagent case classify-turn`。`initial_resume` 继续首轮；`new_case`
返回统一入口重新 dispatch；`followup` 必须返回
`skills/case-attribution/SKILL.md`，由其执行 `start-v1-followup`。不得调用已停用的
`request-followup-query`、`run-followup-queries` 或首轮固定查询执行链。

## 业务确认边界

- 用户反馈 `T` 日问题时，文档解释涉及推荐或开货决策的时间语义按 `T-2` 理解。
- 过期实际耗减必须按同店、同料、同效期窗口、同基本单位汇总销售、有效领用和已完成废弃；固定查询不能覆盖时只能待确认。
- 确认 FIFO 未执行前必须取得前序旧批次数量、目标批次数量、到期仍有剩余的独立证据，并满足数量守恒；四条固定查询无法闭合时只能待确认。
- 缺货必须先由缺货归因主表证明结果日的物料/替换组缺货口径，并由四条公共固定查询核验推荐履约、库存流水和原始盘点；主表零行、失败或无法闭合对象时只能待确认。
- 0、空值、状态异常、被过滤和任务延迟只是追溯节点，不是可直接确认的业务根因。
