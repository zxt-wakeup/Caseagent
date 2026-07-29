# 调查阶段：路由

追问 `route_hint` 与首轮固定执行器共用顶层 `SKILL.md` 的映射。尤其是
`ordinary_replenishment` 必须保留为推荐调查主链路，但落入首轮 profile 时映射为
`unsupported/recommendation_anomaly`；推荐为 0 或状态变化本身不得改判为
`ops_shortage`。

## 目标
- 把用户 case 转成最小可执行 `route_plan`，让后续查数和追代码少读无关材料。
- 只决定“先看哪里”和“为什么先看这里”，不直接判断根因。

## 输入
- 用户描述里的日期、门店、物料、异常字段、异常值、期望值、截图/表格线索和业务模块线索。
- 用户是否要求开发人员版、运营产品版、截图式短答或最终可核验结论。

## 输出 `route_plan`
内部用以下结构记录，不对用户直接输出：

```markdown
route_id: <route_hint 返回的稳定 route id | custom>
route_type: <展示字段异常 | 数量异常 | 缺失异常 | 映射异常 | 规则覆盖异常 | 运营开货异常 | 专项侧链路 | 自定义>
route_role: <main | auxiliary>
first_check_layer: <结果表 | 直接上游 | 中间加工 | 源事实 | 主数据/映射>
must_read:
- <本地文件路径>
target_objects:
- <日期/门店/物料/字段>
target_tables:
- <表或任务名>
object_grain: <菜品 | 单物料 | 同店同组（替换/BOM 物料组） | 店物料 | 任务/订单>
date_alignment: <业务日/计算日/销售日/分区日/小时快照的映射>
first_check_question: <第一条对象查询要区分什么>
query_need: <required | optional | blocked>
trace_need: <字段来源 | 状态覆盖 | 过滤分支 | join/mapping | 公式项 | 同组对比>
fallback: <对象键不足、分区不存在、路由不确定时的下一步>
```

## 路由步骤
1. 先抽取对象键；对象键不完整时，标出最小补齐对象，而不是扩大全仓搜索。
2. 对原始 case 执行一次本地快速路由：`uv run caseagent route --prompt "<用户原始case>" --format markdown`。把返回的主路由和至多一个辅助路由作为初始建议写进 `route_plan`，并把返回的 `local_docs` 加入 `must_read`；不要手工加载完整注册表。`local_docs` 只用 `rg -n` 命中当前对象/字段/表，再读取命中点前后最多 40 行，同一文件不重复读取重叠范围，禁止整篇加载。不得把 route hint 当成不可修改的调查边界。
3. 有明确异常表时把 `knowledge/code/<table>.sql` 放入首查材料；显式任务命中优先于普通关键词。没有明确表时再按快速路由结果收敛。
4. 有明确字段时直接读 `knowledge/metric_links/<field>.md`；字段链路只用于定边界。
5. 不确定模块时读 `knowledge/docs/modules/index.json`，用 `aliases`、`trace_entries`、`core_outputs` 找模块 Markdown。
6. 只在需要理解字段含义、分区或口径时读 `knowledge/table_schema/`。
7. 运营开货、订货、缺货、过期、积压、周转、盘点、收货、库存流水、BOM、损耗率类 case，必须把 `skills/case-attribution/references/ops-playbook.md` 加入 `must_read`。
8. 原始 case 命中运营缺货、运营积压、运营过期、门店缺货、门店积压、门店过期、订多了、没开够、库存过高或库存不足时，优先把主路由设为 `ops_open_goods`；显式“缺货归因表/菜品沽清”等专项结果对象仍优先走对应专项路由。订货推荐为 `T+2` 准备，因此问题日 `T` 的推荐/开货主证据日为 `T-2`。`ops_open_goods` 会自动激活 `ops_check_result`、`ops_inventory_flow`、`ops_inventory_count_detail` 三个强制槽：先查 `dwd_algo_seal_stock_all_index_df` 的运营/中台/算法推荐量和实际订货量，再查库存流水，最后查门店盘点原始明细；三类关键数据完成后才允许按需发散。

## 结果证据驱动的路由修订
- 每次获得结果对象值、状态文案或代码消费关系后重新核验 `route_id`、`route_role`、`object_grain` 和 `first_check_question`；新证据与初始 hint 冲突时立即修订 `route_plan`，并记录触发证据和修订项。
- 若查询结果、状态或代码出现“同组其他物料开货”“替换物料组”“其他物料被选中/开货”“组内排序/顺位”“需求或预测分配到其他物料”等信号，立即把 `object_grain` 从单物料升级为同店同组。此升级是结果驱动的主链路收敛，不是无边界横向搜索。
- 粒度升级后，把第一问改为：同一快照及异常日前后，目标物料和被选中/有资格的同组成员中，谁被排在首位、依据什么排序、需求最终分配给谁。不得继续用单物料空预测、推荐为 0 或状态异常收口。

## 主链路与侧链路优先级
- 用户只说推荐、开货、核查表、推荐量偏高/偏低/为 0 时，默认走 `ordinary_replenishment`；不要因为出现“补货”就跳到二次补货。
- 只有明确出现二次补货/午后缺口/二补结果表、菜品沽清/缺货归因表、KPAD 近 14 天展示、鲜切肉方案、勤益、后端展示、监控告警、拌饭/捞饭或外送用品等强线索时，才把对应侧链路/消费链设为主路由。
- BOM、盘点、库存、预测、单位、果蔬保鲜、人工改量通常是普通补货的窄辅助分支；用户问专项结果表本身时，才把它们设为主路由。
- 侧链路身份必须由显式任务、结果表对象行或代码实际消费入口确认。若首查发现对象不属于该链路，立即回退普通补货或下一个候选，不要沿错误专项继续追。
- 显式任务名或结果对象优先于任何泛词；即使 BOM、预测、盘点等通常是辅助分支，用户明确点名其专项结果任务时也设为主路由。
- 主路由只允许一个，辅助路由至多一个；先回答主路由的 `first_check_question`，未出现反证前不并行展开多个专项。

## Case 类型
- 展示字段异常：订货方式、状态、标签、展示文案和业务认知不一致。先看结果表对象值、最终字段 CASE/SELECT、直接上游字段、触发对象。
- 数量异常：推荐量、订货量、库存、在途、预测、销量偏大或偏小。先看结果表、推荐结果、策略输入宽表、关键事实源表。
- 缺失异常：无推荐、未下发、字段为空、ADS 查不到。先看 ADS/DWD 是否存在、过滤条件、上游是否满足。
- 映射异常：门店、物料、菜品、BOM、单位不符合认知。先看结果对象、映射中间表、主数据/BOM/组织映射、原始关系。
- 规则覆盖异常：最终值不是原始策略值，被配置、标签、特殊品类覆盖。先看最终字段、优先级 CASE、命中的第一条规则、被覆盖前原值。
- 运营开货异常：缺货、过期、积压、人工加量/减量、盘点/收货/流水影响开货。先分清系统推荐偏差、人工改量、基础数据不可信、BOM/损耗率异常。

## 高频字段默认路由
- 订货方式、`order_type`、`hood_order_type`：规则覆盖异常；先查核查表最终值，再查命中分支上游。
- 新品已售天数、`dish_dd`、新品上线天数：映射异常；查新品天数物料表，再查飞书新品菜品和 BOM 映射。
- 推荐量、订货量、`recommendnum`、`real_order_num`：数量异常；查结果表、推荐结果 ADS、策略输出和策略输入关键事实。
- 是否下发、无推荐、查不到、`is_distribute`、`data_status`：缺失异常；先查 ADS 是否存在，再查 DWD 和过滤分支。
- 库存、在途、期初库存、`real_inventory`、`onthewaynum`：数量异常；先查对象值，再追库存快照和在途快照。
- 菜品、BOM、单位、门店编码：映射异常；优先核验映射关系，不先判断算法。

## 参考资料边界
- `src/caseagent/attribution/resources/specialized_route_registry.json`：本地专项路由事实源；日常归因通过 `uv run caseagent route` 读取，不整份加载到上下文。
- `knowledge/manifests/knowledge_distillation_index.json`：源知识覆盖审计清单，只用于维护时检查漏蒸馏和源文档变化；单次 case 不读取。
- `skills/case-attribution/references/routes.md`：只用于更细的类型分类和字段默认路由。
- `skills/case-attribution/references/field-priority.md`：只用于最终展示值被覆盖的优先级确认。
- `skills/case-attribution/references/ops-playbook.md`：只用于运营开货、订货、缺货、过期、积压、盘点、收货、库存流水、BOM、损耗率类 case 分流。
- 5 分钟和 15 分钟节奏属于 `追问工作流`；对象 SQL 由模型在 `查数阶段` 阶段根据当前对象、schema 和代码生成，router 阶段不要读取历史 SQL 模板。

## 禁止事项
- 不把路由判断写成最终原因。
- 不把 route hint 当成最终路由；不得忽略能修订路由或对象粒度的对象证据。
- 不因为字段名相似就跳过对象值核验。
- 不把“缺货”“预测”“盘点”“BOM”等泛词直接当侧链路身份；先看 route hint 的第一问和目标结果表。
- 不把 reference、字段链路、模块文档或表结构升级为根因证据。
