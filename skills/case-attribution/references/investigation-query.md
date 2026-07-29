# 调查阶段：对象查数

## 目标
- 用受限只读查数闭合对象事实，回答“这个日期、门店、物料在目标表里到底是什么值”。
- 只产出查数摘要和失败边界，不直接写最终根因。

## 强制触发
- case 同时具备业务日期或跑数日期、门店线索、物料线索时，首轮必须至少查结果表或直接上游表的对象行。
- 有明确目标表、字段或用户给出的对象值冲突时，必须查目标对象行或说明为什么查数被阻断。
- 门店只有中文名时，把带分区的维表解析写进首条 `actual_result` 查询的受限 CTE/join，并在同一结果中返回精确 `store_code/shop_id`；不要另跑一条没有证据槽的“只找编码”查询。后续 SQL 必须收敛到该精确对象键。

## 标准执行入口
- 先读取当前 case 的 `evidence_ledger.json`；只执行其中 `allowed_next_actions` 列出的动作，并把查询绑定到一个仍为 `open` 的证据槽。
- 使用：`uv run caseagent query --sql "<只读SQL>" --format table --evidence-ledger <ledger.json> --evidence-slot <slot_id> --action-id <action_id> --evidence-output <new-query-artifact.json> --evidence-observation "<一个对象事实>"`。
- 一次查询只能填一个证据槽。查询产物路径不可复用或覆盖；若同一批结果可能说明多个事实，先只记录本次动作要回答的事实，其余槽必须用新的区分性查询或代码证据填写。
- 正式执行入口会先在本地完成只读、分区、`LIMIT`、台账动作和本地 schema 校验，通过后才连接 ODPS；不要再单独执行 `--dry-run`。`--dry-run` 只保留给人工调试，不作为 agent 的标准步骤。
- 查询器会在不改变表、对象键、日期窗口和业务口径的前提下，自动修复本地 schema 能唯一确定的字段大小写、常见等价字段名、唯一分区字段和 ODPS 瞬时连接错误；无法唯一修复时立即返回紧凑错误，再由模型重新判断。禁止自动换相邻表、扩大分区或改写对象条件。
- 同一时刻 `allowed_next_actions` 暴露多个互不依赖的查询动作时，一次生成全部 SQL 文件，并在同一工具调用中按“`status --compact` -> 查询 -> `status --compact` -> 下一查询”的顺序串行执行；每次查询仍只填一个槽。后续 SQL 依赖前一查询返回的新组键、版本或对象值时，不得提前猜值生成。
- 可以用 `--sql-file` 执行落在 `.local/artifacts/` 的临时 SQL。
- 终端只展示前 20 行和截断后的长字段；完整、未截断结果仍保存在独立 evidence artifact。除非人工调试，不使用 `--full-output`。
- 不要临时手写 ODPS 连接脚本，不要在命令、日志或回复里打印 `config/*.yaml` 的凭据值。

## 同组选择的受限查询顺序
- 台账命中 `selection_allocation` 后，程序先暴露候选组动作，再开放排名和需求承接；SQL 由模型根据本地代码和对象键生成，每条仍须通过统一只读查数入口，查询分为三类：
  - `discover_group_members` -> `actual_group_members`：一个 SQL 内先锁定异常日最新策略版本，从 `calc_log.tgt_inv.dish_status` 解析实际消费菜品（目标库存阶段异常时回退 `err_log`），映射唯一 `dish_unicode + materia_relate_id` 后直接返回该组完整成员和 `strategy_version`。
  - `compare_group_ranking` -> `ranking_change`：查正常日/异常日前后第一顺位和排序输入。
  - `trace_demand_recipient` -> `demand_recipient`：查实际进入需求分配 join 的首选物料。
- `discover_group_members` 不接受预设组键：先由策略实际消费关系定位 `dish_unicode + materia_relate_id`，再返回完整成员；排名和需求承接查询必须原样使用该查询确认的组键，不得用展示用替换组编码代替计算组键。
- `actual_group_members` 的结果必须恰好包含一个非空组键。空结果、多个不同组键或结果可能被 `LIMIT` 截断时记录 `failure_boundary`，不得任选第一组或把不完整候选组确认成证据。

## 运营缺货/过期/积压强制查询
- `route_id=ops_open_goods` 时，台账自动开放三项独立动作：`query_ops_check_result -> ops_check_result`、`query_ops_inventory_flow -> ops_inventory_flow`、`query_ops_inventory_count_detail -> ops_inventory_count_detail`。三次查询必须使用独立 artifact，一次查询不得同时填多个槽。
- 所有订货推荐用于 `T+2`：问题发生日 `T` 是结果日，`T-2` 才是推荐/开货决策主证据日。`ops_check_result` 必须查询 `argo_2.dwd_algo_seal_stock_all_index_df` 的 `T-2..T` 对象行，并在 `order_data=T-2` 的行同时返回 `order_date_recommend_byyy`（运营推荐量）、`order_date_recommend_byzt`（中台推荐量）、`order_date_recommend`（算法推荐量）和 `order_date_real_order`（实际订货量）。其他推荐核查表或实际订单表只能作为后续补充，不能替代该槽。
- `ops_inventory_flow` 查询同门店、同物料、同业务窗口的库存流水，同样必须显式覆盖问题业务日 `T-2` 至 `T`，至少返回事件时间、变动类型、变动前数量、变动量和变动后数量；按代码实际消费口径选择 `dwd_chain_scm_material_record_df` 或 `dws_chain_scm_material_change_record_df`。
- `ops_inventory_count_detail` 必须独立查询 `udi.ods_chain_scm_inventory_count_details_df` 的目标门店、目标物料盘点原始明细，并用盘点业务时间覆盖 `T-2..T`；至少返回盘点时间、盘点库存/可用库存、盘差、状态和删除标识。不得用核查表库存字段、理论库存或库存流水代替。
- 三个槽都为 `confirmed` 才允许输出 confirmed；查询失败时必须分别把对应槽记为 `blocked`、写清 `failure_boundary` 并将结论降级为 pending/blocked。任一槽仍为 `open` 时，`close_allowed=false`。完成三类关键数据后，再根据对象差异补充订单操作日志、签收、策略输入、BOM、损耗率或其他数据。

## 消耗品盘点明细强制查询
- 路由或对象证据确认物料为消耗品时，台账自动开放 `query_consumables_inventory_count_detail -> consumables_inventory_count_detail`；该槽未查询或未明确记录阻断边界时不得收口。
- 必须查询 `udi.ods_chain_scm_inventory_count_details_df` 的目标门店、目标物料原始盘点明细，返回盘点时间、盘点库存、盘点前可用库存、盘盈盘亏、状态和删除标识；不能用核查表、理论库存结果或库存流水代替盘点明细。
- SQL 继续遵守分区、精确门店/物料键和 `LIMIT` 约束。查询无权限或分区不可用时，将该槽记为 `blocked` 并写明 `failure_boundary`，结论只能为 pending/blocked。

## 查数安全
- 只读查数必须限制分区，禁止全表扫描。
- 分区表必须显式加 `ds`、`SUBSTR(ds,1,8)` 或等价分区范围条件。
- 必须尽量使用精确对象键：`shop_id`、`store_code`、`material_code`。
- 每条对象级 SQL 必须加 `LIMIT`；聚合查询也要限定目标对象和日期范围。
- 小时分区不确定时先查目标日期候选小时或 `MAX_PT`，再按对象键收窄。

## 查询收缩与扩展门禁
- 目标表明确后，查询前先用目标表 schema、代码实际字段和分区定义做预检；不要用失败 SQL 探测字段，也不要默认 `SELECT *`、全小时或所有上下游。
- 每条 SQL 必须绑定一个未闭合证据槽，并在执行后更新 `query_result` 或 `failure_boundary`。结果没有新增对象事实、反证或边界时，停止同范围重试。
- SQL 失败时先区分字段/schema、分区、对象键、权限和安全校验问题；只有修正了对应假设才允许重试。直接换相邻表、扩大日期或增加字段不算修正。
- 扩大查询范围必须写明当前目标链路无法回答的证据槽和上一条查询的 failure boundary；出现新反证或对象范围变化时可以扩展，默认查询次数不是硬上限。

## 链路身份、业务日期与粒度预检
- SQL 执行前从 `route_plan` 固定三件事：`route_id`、`date_alignment`、`object_grain`。三者任一未知时，第一条查询只用于补齐它，不直接比较异常值。
- 日期必须区分用户业务日、结果分区、计算日、销售日、订单/交货日、盘点业务日和小时快照；只比较代码实际消费的同一时点。沽清看板、二次补货、KPAD、勤益、后端/监控、盘点和预测专项不得用普通核查表日期直接替代。
- 粒度必须区分菜品、单物料、替换物料组、门店物料、订单/任务和聚合指标。用户看单行但代码按组计算时，查询必须同时拉同店同组成员；聚合结果异常必须回到同口径明细样本。
- 每次获得查询结果、状态文案或代码消费关系后重新判断粒度。若出现“同组其他物料开货”“替换物料组”“其他物料被选中/开货”“组内排序/顺位”“需求或预测分配到其他物料”等信号，立即记录 `grain_transition: 单物料 -> 同店同组`，不得继续按单物料收口。
- 粒度升级后，必须在代码实际消费的同一快照中查询目标物料和被选中/有资格的同组成员，并对比异常日前后至少两个日期；核验组键、成员资格、排名/顺位、排序依据、实际选中物料和需求/预测分配对象。查询仍须使用分区、精确门店/组键和 `LIMIT`。
- 无法确定组键、被选中物料或有资格成员时，记录 `group_check: blocked` 和具体 `failure_boundary`；后续结论只能 `pending`，不得确认单物料空预测、推荐为 0、状态异常或任务延迟为根因。
- 跨层比较前记录 `layer_equivalence`：对象键、业务日期、分区/版本、单位和聚合粒度是否等价。未等价时只记录“口径未对齐”，不能据差值判断首次异常层。
- 侧链路或消费链首查无对象行时，先校验链路资格和业务日期；确认对象不属于该链路后，把结果作为路由反证返回 router，不沿专项链路扩大查询。拌饭/外送用品等没有专项计算任务的运营知识，只能帮助定位主数据/BOM/单位/库存入口，不能当对象事实。

## 查询步骤
1. 从 `route_plan` 选择首查表和字段；优先结果表或直接上游。
2. 只用 `rg -n` 命中目标表、字段和分区定义，再读取命中点前后最多 40 行；同一文件累计不超过 120 行，禁止重复读取重叠区间或整份模块文档。
3. 写最小 SQL：日期/分区、门店、物料、关键字段、`LIMIT`。SQL 由模型依据当前对象和代码生成，不读取或套用预制 SQL 模板。
4. 当前同时允许多个独立查询动作时，一次生成对应 SQL 文件并串行执行；正式执行自动先校验，不另跑 dry-run。记录表、分区、对象键、关键字段值、行数。
5. 根据查询结果、状态文案和已读代码重新核验 `route_plan` 与对象粒度；命中同组信号时，先完成同店同组、同快照、异常日前后的对比查询，再继续上追。
6. 若目标表无记录，按当前 `route_plan` 继续查直接上游或写清缺失层级。
7. 若脚本失败、对象键无法收敛、分区不存在、安全校验拒绝或同组查询无法闭合，输出 `failure_boundary`，不得包装成 confirmed。
8. 若出现“当前源明细有值、中间聚合或覆盖层为 0/缺失”的对象值冲突，查数摘要必须标注表层级等价性：该明细表是否是代码实际读取的上游、分区/运行快照是否一致、join key/mapping key 和过滤条件是否闭合；未闭合前只能把当前明细记为反证线索，不能当作源头事实。

## 查数摘要格式
内部记录即可，不必直接给用户：

```markdown
query_result:
- table: <表名>
  partition: <ds/data_time/MAX_PT>
  business_time: <业务日/计算日/销售日/订单日/盘点日/小时快照>
  object_key: <store_code/shop_id/material_code/date>
  object_grain: <菜品/单物料/同店同组（替换/BOM 物料组）/店物料/订单或任务>
  grain_transition: <none | 单物料 -> 同店同组: 触发证据>
  group_check: <not_required | complete: 同快照及前后日期已核验 | blocked: 组键/成员/快照缺口>
  fields: <关键字段=值>
  rows: <行数>
  layer_equivalence: <aligned | not_aligned: 原因>
  meaning: <这个值说明什么现象>
failure_boundary: <无 | 脚本失败 | 对象键不足 | 同组对象无法闭合 | 分区不可用 | 安全校验拒绝 | 权限不可用>
```

## 常用首查方向
- 展示字段异常：查核查表最终字段及其直接上游字段。
- 数量异常：查推荐量、订货量、库存、在途、销量、预测、策略输入关键事实。
- 缺失异常：对比 ADS 与 DWD 是否存在，并看过滤状态、下发状态和推荐量。
- 映射异常：查映射中间表、主数据、BOM、组织关系和有效分区。
- 理论库存类：必须拆出最近盘点库存、盘点后收货/在途、盘点后消耗或桌使用量。
- 交易/营业额驱动的消耗品数量异常：结果层和覆盖源表同为 0 后，继续对比交易源表、加工明细、门店编码到标准门店的映射后层和营业额聚合层；当前相似明细非 0 时，先核验它是否等价于代码上游和目标标准门店，不直接归因到运行快照或重跑。

## 禁止事项
- 不省略分区条件或 `LIMIT`。
- 不用 `store_name LIKE '%xx%'` 作为最终证据。
- 不把查到的现象直接当根因；触发机制交给 `追溯阶段`，原因草稿交给 `编排阶段`。
- 不因为用户给了 benchmark、gold answer 或历史答案就跳过生产对象值核验。
