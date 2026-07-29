# 专项根因追溯门禁

本 reference 用于 `追溯阶段` 已确定主路由后的快速追溯。它只规定最短闭环和停止边界，不替代对象级只读查数、目标任务源码和当前代码位置索引。

通用顺序固定为：**结果层对象值 -> 首次异常层 -> 能触发该异常的源事实 -> 下游影响**。默认先展开一个最能区分竞争假设的问题；未形成已选中、已反证或带具体 failure boundary 的待确认结论时继续补最小证据，不设动作次数上限。单对象预测缺失时并行核验最小竞争假设集，但不展开无区分力的整套上游模块。

## 普通开货

- **链路身份**：用户只说开货、推荐、补货、核查表、推荐量高低或为 0，且没有二次补货结果表、午后补货或 11 点后补救等明确标识时，走普通智能开货。过期、积压和缺货反馈只是现象分流，不自动改变主链身份。
- **最小对象键/时间**：门店编码或 `shop_id` + `material_code` + 推荐销售日 + 计算日/小时分区 + 推荐版本；涉及人工调整时再加订单或任务键。必须区分推荐日、下单日、预计到货日和业务销售日。
- **追溯顺序**：核查/展示结果 -> DWD 核查对象 -> 策略输出 -> 策略输入 -> 首个异常项（目标库存、期初库存、在途、预测、路由、规格或后处理）-> 对应源事实。缺行时逐层确认“最后有行”和“第一层无行”；有行但数量异常时只拆第一个发生偏差的公式项。
- **区分性查询问题**：同店料同版本在核查、策略输出、策略输入各有无行？原始推荐、修改后数量和实际下单第一次在哪层分叉？过期/积压是哪一个订货日开始多订，是系统推荐增加还是人工加量？推荐为 0 是策略算 0、库存抵扣、状态置零还是规格取整？推荐非 0 但不足时，替换实际消耗或实际期初库存的反事实能否跨过一个开货规格？
- **代码入口**：`knowledge/code/ads_algo_material_recommend_check_df.sql`、`knowledge/code/dwd_algo_material_recommend_check_df.sql`、`knowledge/code/ads_material_recommend_num_di.sql`、`knowledge/code/dwd_strategy_inputdata_merge_hf.sql`、`knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`、`knowledge/code/strategyRoute.py`、`knowledge/code/beginningInventory.py`、`knowledge/code/deduct.py`、`knowledge/code/spec.py`、`knowledge/code/hood.py`、`knowledge/code/ads_check_strategy_log_di.sql`。
- **fail-close**：只有状态文案、周转天数经验阈值、通用公式或当前回填后的源表时，只能写待确认；必须补跑数当时版本的对象值和首个异常项。不能用“周转低于 2 天”单独确认安全库存不足，也不能用推荐结果正常反证午后专项链路。
- **停止条件**：已证明同一对象窗口内首个异常项、根因触发事实和代码触发机制，相邻层对象值一致，且仍能完整解释现象的竞争假设均已处置时停止。只停止已证明无区分力的策略分支；未核验的方向不得记为已排除，也不得继续无边界全仓扩散。

## 物料缺货与菜品沽清

- **链路身份**：必须是菜品沽清/售罄、物料或替换组缺货、缺货归因主表/看板。单纯推荐量异常仍走普通开货；运营沽清原因也不能直接替代算法缺货链路身份。
- **最小对象键/时间**：门店 + 菜品 + 物料或替换物料组 + 沽清业务日 + 归因日/`adb_time`。沽清经营窗口按业务日 08:00 至次日 08:00 核验；推荐日、订单日、签收日和沽清日分别对齐。
- **追溯顺序**：BI/聚合结果 -> 缺货归因主表 -> 归因预处理 -> 菜品售罄与门店菜品物料底表 -> 替换组期初可用库存/实际消耗 -> 推荐、下单、发货、签收、预测或期初库存源事实。先证明菜品沽清，再证明物料组缺货，最后解释有序命中的一级原因和需要继续下钻的二级原因。
- **区分性查询问题**：该菜品在经营窗口内是否真实沽清？对应替换物料组是否在同一业务日被打空，而非仅单物料低库存？对象是否属于智能开货范围？实际下单/发货与替换组推荐量谁更低？截至用货业务日的签收是否小于发货？若一级为算法推荐偏低，异常先出现在兜底、预测、期初库存还是其他策略项？聚合异常能否回到同一 `adb_time` 的主表明细？
- **代码入口**：`knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`、`knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`、`knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`、`knowledge/code/dwd_jxc_store_material_sellout_attribution_main_df.sql`、`knowledge/code/dwd_jxc_store_material_sellout_attribution_postprocess_df.sql`。
- **fail-close**：只看到菜品沽清、聚合占比、`reason/sub_reason` 或单物料库存时不得确认根因。缺主表明细、替换组缺货事实、原因对应的订单/签收/推荐对象值或直接代码规则时，降级为待确认。
- **停止条件**：若未满足物料组缺货口径，停止该链并明确“不是当前缺货归因口径”，再按菜品操作、备菜或库存准确性重路由；若满足，则在首个能解释一级/二级分类的源事实闭合后停止，不把原因标签再拆成并列根因。

## 库存

- **链路身份**：目标必须落到实时/剩余/可用库存、替换组库存、在途、理论库存、负库存或相应告警；先写明口径，不能笼统使用“库存”。
- **最小对象键/时间**：`shop_id` + `material_code` + 替换物料组（如有）+ 业务日 + 快照小时/告警分区。涉及在途再带订单行、交货日、签收提交时间；涉及理论库存再带最近盘点日和实际可用日。
- **追溯顺序**：核查/告警/展示结果 -> 库存或在途汇总 -> 单物料/替换组快照 -> 订单、签收、盘点或库存流水 -> 首次改变库存余额的业务动作。理论库存按“最近可信盘点起点 -> 盘点后到货 -> 滚动消耗 -> 计算日/实际可用日”追；负库存按余额首次由非负跨为负数的流水追。
- **区分性查询问题**：业务比较的是剩余库存还是扣预占后的可用库存？展示值是单物料还是替换组按换算比例汇总，组内负数是否先归零？订单在目标小时前已提交签收，还是门店已收但系统仍应算在途？今日/未来/近 6 天在途窗口是否混用？理论库存的最近盘点、盘后到货和每日消耗哪一项首先偏离？哪条业务流水首次让余额跨零？
- **代码入口**：`knowledge/code/dwd_stock_goods_inventory_snapshot_di.sql`、`knowledge/code/dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql`、`knowledge/code/dwd_scm_inventory_replace_hf.sql`、`knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`、`knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`、`knowledge/code/dwd_stock_opengoods_signfor_hi.sql`、`knowledge/code/dwd_stock_opengoods_ontheway_material_replace_hf.sql`、`knowledge/code/ads_argo_realtime_inventory_ontheway_hf.sql`、`knowledge/code/dwd_algo_theory_stock_df.sql`、`knowledge/code/dwd_jxc_negative_inventory_di.sql`。
- **fail-close**：展示库存、当前最新快照或告警标题不能替代策略当时消费的小时分区。未核验库存口径、替换组、单位、签收时点或首次跨零流水时，只能写待确认；负库存原因不能默认写成 BOM 或销售扣减。
- **停止条件**：已找到首次改变目标口径的业务动作及相邻层对象值后停止。若展示和策略消费口径不同，分别说明，不强行合并；若库存源正常而异常首次出现在推荐公式，回普通开货链。

## 盘点

- **链路身份**：先二选一：解释“为何进入/未进入盘点清单”，或解释“该盘点是否影响库存/推荐”。盘点异常标签只能证明清单资格，不能自动成为推荐根因。
- **最小对象键/时间**：门店 + 物料 + 盘点任务/任务组 + 盘点提交时间 + 盘点业务日 + 结果表分区；同时保留盘点前可用库存、盘点量和盘差。21:00 及以后任务或明细可能归次日业务日。
- **追溯顺序**：盘点结果/清单 -> 结果任务过滤与阈值 -> 盘点任务状态和明细 -> 客户商品/库存对象资格。只有问题涉及推荐时，才继续追盘点 -> 理论库存 -> 策略输入 -> Python 期初库存 -> 核查结果。
- **区分性查询问题**：问的是清单资格还是推荐影响？最近一次盘点是否就是运行日对象？盘差绝对值、盘差率和分母是否同时满足目标表阈值？任务组、任务状态、盘点类型、盘点人和品类过滤是否命中？21 点切日后业务按哪天查询？该次盘点是否实际成为理论库存起点，并被目标版本期初库存采用？盘点后收货是否足以解释盘盈/盘亏？
- **代码入口**：`knowledge/code/ads_scm_recent_change_tag_df.sql`、`knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`、`knowledge/code/ads_argo_inventory_detail_df.sql`、`knowledge/code/ads_argo_incomplete_inventory_details_df.sql`、`knowledge/code/dwd_algo_theory_stock_df.sql`、`knowledge/code/dwd_strategy_inputdata_merge_hf.sql`、`knowledge/code/beginningInventory.py`。
- **fail-close**：清单命中、准确率标签或专项客户商品关系均不能单独证明推荐发生变化。没有盘点任务/明细对象值、切日口径、理论库存消费和策略版本时，推荐影响只能写待确认。
- **停止条件**：清单问题在资格/阈值首次命中处停止；推荐问题只有在盘点值沿理论库存和期初库存实际传导到目标版本后才停止。若未被消费，明确排除“盘点导致本次推荐”。

## 菜品预测

- **链路身份**：区分菜品监控 badcase、物料级预测、菜品转物料和预测对推荐的影响。监控异常只说明监控口径命中；推荐问题必须证明预测被物料化并进入目标库存。
- **最小对象键/时间**：门店（兼容新旧编码）+ 菜品；进入推荐后再加 `material_code`。同时固定预测销售日、计算日、模型/ADS 分区、策略小时分区、模型来源和转物料 `type`。结果、状态或代码消费关系出现“同组”“替换组”“其他物料开货/被选中”或“组内顺位”时，强制升级为同店同组粒度。
- **追溯顺序**：监控/推荐结果 -> 最终菜品预测 -> BOM 与物料关系选择 -> 物料预测 DWD -> 物料预测 ADS -> 融合 JSON -> 策略输入/目标库存。每层按同一预测销售日对齐，首次缺行或首次数值改变即为候选异常层。
- **区分性查询问题**：最终模型同店菜日是否有行，实际销量和监控双阈值是否满足？目标物料在目标日是否有效且具备承接资格？当前映射/BOM 是否选中目标关系？同店同组候选的排序依据、首位对象和需求承接去向是否变化？目标物料在哪个过滤点首次消失？上游是否在下游实际消费快照前可见？目标物料在 DWD 的 `dish/tak/其他` 哪个分支出现？ADS 是否被手工权重、小料台替换、聚合或非正数兜底改变？融合 JSON 和策略输入是否读取同一销售日、来源与物料？
- **代码入口**：`knowledge/code/ads_forecast_dish_sale_monitor_df.sql`、`knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`、`knowledge/code/ads_forecast_dish_sale_data_df.sql`、`knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`、`knowledge/code/dwd_bom_relate_view_df.sql`、`knowledge/code/dwd_material_relate_priority_df.sql`、`knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`、`knowledge/code/dwd_strategy_inputdata_merge_hf.sql`。
- **fail-close**：空预测、推荐为 0、异常状态和事后 `write_time` 都不是根因证据。对象资格、映射/BOM、同店同组排序与需求分配、过滤、平台时效任一竞争方向未处置时，不得确认唯一根因；缺物料化、融合 JSON、策略消费任一层对象值时，只能说明预测侧异常，不得外推推荐影响。
- **停止条件**：若预测在策略实际消费前未异常，停止并排除预测主因；若首次异常已定位，只有该层直接规则、根因触发事实和仍可解释现象的竞争方向全部闭合后才停止，不继续扩展未被当前生产链消费的实验模型。

## BOM

- **链路身份**：目标是缺 BOM、BOM 选中不符、菜品/物料映射缺失、单位用量/损耗异常、菜品状态，或 BOM 对预测/推荐的影响。源配置中“存在 BOM”不等于当前门店菜品选中了该关系。
- **最小对象键/时间**：门店/POS 门店 + 菜品 + 目标物料 + `bom_relate_id`/物料关系 ID + BOM、菜品状态和下游消费各自分区；还要记录渠道、区域层级、有效/删除状态和单位。
- **追溯顺序**：预测/状态/推荐结果 -> 当前门店菜品选中的 BOM 关系 -> 有效 BOM 物料 -> 物料关系优先级 -> 库存单位用量、单位换算和损耗 -> 菜品转物料或状态规则的实际消费。菜品状态问题先查全量店料菜品状态，再看代表菜品聚合。
- **区分性查询问题**：目标关系在当前分区、渠道和门店/城市/全国层级是否有效？多候选时白名单、BOM 标签、替换组库存、类型和排序为何选中这一套？目标物料是否有效且被最大用量规则保留？物料关系优先级 `rn=1` 是否选中其他物料？库存单位能否换到物料基本单位，损耗率如何改变数量？聚合状态是否只随机展示一个代表菜品？下游是否真的消费该 BOM 结果？
- **代码入口**：`knowledge/code/dwd_bom_relate_view_df.sql`、`knowledge/code/dwd_jxc_bom_base_data_df.sql`、`knowledge/code/dim_jxc_bom_base_df.sql`、`knowledge/code/dwd_material_relate_priority_df.sql`、`knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`、`knowledge/code/dwd_dish_status_df.sql`、`knowledge/code/dwd_dish_data_aggregate_df.sql`、`knowledge/code/dwd_dishnew_bom_material_df.sql`。
- **fail-close**：配置存在、展示维表有物料、缺 `bom_relate_id`、代表菜品下架或单位倍数相似，都只是追溯线索。未闭合当前选中关系、有效物料、优先级、单位/损耗和实际消费者时，只能写待确认。
- **停止条件**：若当前选中 BOM 及物料化结果正常，停止并排除 BOM 主因；若下游根本未消费该关系，也停止在“未造成当前结果”。只有首次选择/映射/换算异常与下游影响同时闭合，才确认 BOM 根因。

## 跨类门禁：平台、依赖和任务延迟

平台/调度只能作为一个竞争假设，**不得因缺数、旧值、任务耗时长、事后 `write_time` 或重跑恢复就默认成为根因**。

只有以下五项全部闭合，才能确认“上游未在消费窗口完成”：

1. **实例时间线**：直接上游实际完成时间晚于目标任务开始/读取时间或固定推送窗口，形成“下游先读、上游后到”的完整实例证据。
2. **实际消费快照**：目标代码和实例实际读取的分区、小时、`MAX_PT` 或版本已确认，未用事后最新分区替代历史快照。
3. **历史对象可见性**：目标对象的正确值在消费时点不可见，且事后回填前后的同一对象值可对比。
4. **影响范围**：同批数据量、状态分布和同类对象受影响范围与任务级延迟一致；单对象缺行不能据此确认平台问题。
5. **业务替代机制**：对象资格/有效状态、映射/BOM、同店同组排序与需求分配、过滤等能解释该单对象缺口的方向已逐项反证。

区分性问题：上游是否在下游消费前成功产出目标分区？下游实际读到哪一分区/小时/版本？消费时点目标对象是否可见？延迟是否影响同批同类对象？回填前后的同一对象值是什么？对象是否因资格、映射、组内排序或过滤而只在目标物料上消失？

fail-close：上述五项缺任一项，只能写“待确认任务时效”，不能写平台资源、DataWorks、依赖缺失或任务延迟为确定性根因。若业务源事实已在消费前异常，或业务选择机制已能解释单对象缺口，应回对应业务链并停止平台假设。

停止条件：五项全部闭合，且代码读取旧/空快照直接产生当前结果时，才收口为“上游未在消费窗口完成”；资源排队、同步瓶颈等更深平台原因仍需独立运行证据，否则不继续下钻。
