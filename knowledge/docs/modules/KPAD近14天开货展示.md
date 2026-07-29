# KPAD近14天开货展示模块

## RAG 检索摘要

KPAD 近 14 天开货展示是一个面向门店平板展示的独立消费场景。它每天消费门店物料进销事实，把门店物料的近期到货、销售/消耗和预计到货日上传给 KPAD 或推荐核查展示链路，用于回答“某个门店物料最近是否开货、到货多少、展示日期为什么是这一天”。

常见同义说法：KPAD、kpad、展示平板、近14天开货、过去14天到货、近期到货、开货展示、昨日到货、预计到货日、`last14_arrived`、`ads_jxc_scm_shop_material_purchase_sales_df`。

## 业务定位

该模块不是推荐量计算模块，而是 KPAD/核查展示用的每日进销上传模块。核心事实表是 `alg_prd.ads_jxc_scm_shop_material_purchase_sales_df`，粒度是门店、物料、业务日期。

业务上它用于展示：

- 昨日或近期是否发生到货，以及到货数量。
- 当天销售/消耗数量，部分消耗品会用桌数或外卖营业额推算消耗覆盖库存流水销售。
- 推荐核查表中的预计交货日期如何映射成展示日期。
- 过去 14 天到货 JSON 为什么为空、缺某天、数量不一致或日期不符合业务认知。

## 核心链路

主链路：供应链物料变动记录 + 单位换算 + 消耗品桌数/营业额推算 + 本表历史分区补零 + 推荐核查表预计交货日期 -> `ads_jxc_scm_shop_material_purchase_sales_df` -> 推荐核查表 `last14_arrived` -> KPAD/后端展示消费。

推送成功判断：`alg_prd.ads_jxc_scm_shop_material_purchase_sales_df` 是 KPAD 进销数据上传结果表；目标分区、门店、物料有记录，即表示该对象数据已成功推送到 KPAD。`argo_2.ads_algo_material_recommend_check_df` 不是 KPAD 推送成功的判断表，它在本模块中只用于提供预计交货日期、聚合/透传 `last14_arrived` 等核查展示字段，不能以该表的 `is_distribute`、`data_status` 或推荐核查推送版本记录替代 KPAD 推送判断。

排查顺序：

1. 先查 `alg_prd.ads_jxc_scm_shop_material_purchase_sales_df` 目标分区、门店、物料是否有记录。
2. 如果展示为空，确认近 14 天是否存在 `purchase_num > 0` 且 `data_time = ds + 1` 的记录。
3. 如果数量不对，先核对供应链物料变动记录中的到货变更和单位换算，再看近 5 天同业务日期回看修正。
4. 如果销售/消耗不对，确认是否命中消耗品或小料台推算口径；推算值存在时会覆盖原库存流水销售。
5. 如果日期不对，分别检查 8 点业务日切分、近 14 天补零、近 5 天回看，以及预计交货日期补充记录。

## 核心产出

- `alg_prd.ads_jxc_scm_shop_material_purchase_sales_df`：KPAD/核查展示用门店物料每日进销事实，按 `ds=${bizdate}` 写入；目标门店物料在该表有记录即可判断 KPAD 数据推送成功。
- `last14_arrived`：推荐核查表聚合字段，从本表近 14 天到货记录拼成 JSON 后透传展示。

核心字段：

- `shop_id`：门店 ID。
- `data_time`：业务展示日期。
- `material_code` / `material_name`：物料编码和名称。
- `purchase_num`：到货数量，单位换算后写入基础口径。
- `sales_num`：销售/消耗数量，可能来自库存流水销售，也可能来自桌数或营业额推算。
- `ds`：上传任务分区，不一定等同于 `data_time`；下游近 14 天展示要求 `data_time = ds + 1`。

## 任务级代码链路

### `ads_jxc_scm_shop_material_purchase_sales_df.sql`

代码位置：`knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`。

输出：`alg_prd.ads_jxc_scm_shop_material_purchase_sales_df`，按天分区。

主要输入：

- `udi.ods_chain_scm_material_change_record_df`：供应链物料变动记录，到货取 `ADD_ORDER_GOODS`，销售取 `REDUCE_SALE`。
- `alg_prd.dwd_jxc_scm_stock_material_unit_df`：物料单位换算，按 `unit_molecule / unit_denominator` 转基础口径。
- `argo_2.dwd_small_start_inventory_df`、消耗品策略配置、桌数预测/实绩、外卖营业额：用于部分消耗品销售/消耗推算。
- `alg_prd.ads_jxc_scm_shop_material_purchase_sales_df` 历史分区：用于近 14 天补零和近 5 天到货回看修正。
- `argo_2.ads_algo_material_recommend_check_df`：读取推荐核查表预计交货日期，生成预计到货日记录；不能作为 KPAD 推送成功依据。

核心处理：

- 业务日按 8 点切分：读取 `${bizdate}` 当天 08:00 到 `${today}` 当天 08:00 的物料变动。
- 到货和销售先从物料变动记录汇总，再按物料单位换算成基础数量。
- 对有消耗品推算结果的门店物料，`sales_num` 优先使用推算值；没有推算值时保留物料变动记录中的销售出库。
- 从本表近 14 天历史分区补出“今天没有变动但历史出现过”的门店物料，数量置 0，保证展示窗口不断档。
- 写入前回看本表近 5 天同门店、同物料、同业务日期到货汇总，用回看结果作为最终 `purchase_num`，用于修正跨分区落入同一业务日期的到货。
- 额外根据推荐核查表的 `deliver_date` 生成一条预计到货日记录；如果没有预计交货日期，则使用 `${today}`，销售写 0。

关键代码证据：

- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql:170-194`：从物料变动记录取到货和销售，并做单位换算。
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql:205-221`：从近 14 天历史记录补零。
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql:222-242`：合并补零记录和当日变动记录，消耗品推算销售存在时覆盖原销售。
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql:244-261`：写入时回看近 5 天同业务日期到货数量，作为最终昨日到货展示。
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql:262-277`：按推荐核查表预计交货日期补预计到货日记录。

### `dwd_algo_material_recommend_check_df.sql`

代码位置：`knowledge/code/dwd_algo_material_recommend_check_df.sql`。

输出：推荐核查表 DWD 明细中的 `last14_arrived`。

处理逻辑：读取 `ads_jxc_scm_shop_material_purchase_sales_df` 近 14 天记录，只保留 `purchase_num > 0` 且 `data_time = ds + 1` 的到货，按日期倒序拼成 JSON。

关键代码证据：

- `knowledge/code/dwd_algo_material_recommend_check_df.sql:2535-2546`：从本表聚合 `last14_arrived` 并关联到推荐核查表。

## 常见归因结论

- KPAD 近 14 天没有展示，最常见原因是近 14 天没有满足 `purchase_num > 0` 且 `data_time = ds + 1` 的记录；本表有 0 记录不代表下游会展示到货。
- 展示数量与业务到货不一致，优先看物料变动记录的到货变更、单位换算，以及本表近 5 天同业务日期回看是否把历史分区数量覆盖进来。
- 展示日期与认知不一致，优先看 8 点业务日切分、预计交货日期补充记录，以及下游 `last14_arrived` 对 `data_time = ds + 1` 的过滤。
- 销售/消耗数不符合库存流水，先确认该物料是否走消耗品、小料台、桌均或营业额推算；命中时推算值会优先于销售出库。

## 已到货、在途和收货即领用边界

- `last14_arrived` 表示已满足到货展示条件的历史记录，`trans_inventory_today` 表示开货后仍未收的今日在途；两者不是同一事实，也不能互相反证。同一订单早晨已经收货时，可能进入 `last14_arrived` 而今日在途为 0。
- 展示到货偏高或运营认为不应展示时，补查 `knowledge/code/dwd_argo_revice_collect_date_df.sql`。该任务从销售订单用途表识别 `usage_type='RECEIVE_TO_COLLECT'` 的收货即领用订单，并关联订单明细保留门店、订单和物料身份。
- 命中收货即领用只提供候选边界：还要证明当前 KPAD、库存、在途或推荐任务实际消费该识别结果。否则不能断言相关到货已被排除，也不能用它解释推荐量。
- 消耗品销售/消耗可能由桌均或千元营业额推算覆盖库存流水销售。桌均分支需核验实际桌数及预测桌数兜底；外卖分支需核验业务类型对应营业额。KPAD 消耗偏差不能只对比 `REDUCE_SALE`。

排查这类 case 时固定同一业务日、门店、物料和订单，分别列出已到货、未收到货、收货即领用标识、原库存流水销售和消耗品推算销售，再判断首次差异。

## 排查边界

- 本模块只解释 KPAD/核查展示所需的近 14 天到货、每日进销和预计到货日上传口径，不解释推荐量为什么生成或不生成。
- `ads_algo_material_recommend_check_df` 相关的推荐核查推送、`is_distribute`、`data_status`、推荐量状态，不能用来证明 KPAD 推送是否成功；涉及 KPAD 推送成功应回到 `alg_prd.ads_jxc_scm_shop_material_purchase_sales_df`，按目标分区、门店、物料核验是否有记录。
- 如果问题是“推荐量为 0、状态解释、是否下发”，转查 `推荐核查表`、`策略输入宽表` 和 `订货策略` 模块。
- 如果问题是“库存、在途、理论库存影响期初库存”，转查 `库存与在途` 模块。
- 如果问题是“后端有无展示、字段映射、轻量推送”，转查 `后端推送与字段映射` 模块。
