# inventory_level

## 指标关键字
- `inventory_level`
- `库存水位线`

## 指标含义
- 字段类型：`STRING`
- 业务口径：库存水位线

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`库存与在途 / 策略输入宽表 / 订货策略`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`库存与在途 / 策略输入宽表 / 订货策略`
- 排查意图：按库存源、在途源、替换物料集汇总、库存变动基础表、理论库存、策略输入、Python 期初库存和核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 库存查询源快照 | `src_seal_stock_scm_inventory_day_di`（当前代码快照未包含任务文件） | 库存流水缺失时的库存兜底来源，先确认源分区和库存字段。 |
| 2 | 库存流水小时快照 | `dwd_stock_goods_inventory_snapshot_di.sql` | 按小时切点取最新库存流水或库存查询兜底，形成单物料实时库存。 |
| 3 | 替换物料集库存汇总 | `dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf.sql` | 将同组可替代物料库存按换算比例汇总并回填。 |
| 4 | 在途订单快照 | `dwd_stock_goods_ontheway_snapshot_hf.sql` | 按订单、签收、取消状态和单位换算形成单物料在途。 |
| 5 | 当天签收补充 | `dwd_stock_opengoods_signfor_hi.sql` | 补充当天库存快照后发生的开货收货入库。 |
| 6 | 替换物料集在途汇总 | `dwd_stock_opengoods_ontheway_material_replace_hf.sql` | 把在途和当天签收按替换物料集聚合并回填。 |
| 7 | 库存变动基础表 | `dwd_jxc_sale_stock_change_base_hf.sql` | 以门店物料主数据为主表合并接收、销售、库存、在途和历史开货。 |
| 8 | 盘点明细源 | `src_chain_scm_inventory_count_details_df`（当前代码快照未包含任务文件） | 涉及盘点、盘差和最近盘点日时先确认明细回抽。 |
| 9 | 最近盘点异常判断 | `dwd_algo_inventory_count_isnormal_df.sql` | 判断盘点是否受收货异常影响，供理论库存修正。 |
| 10 | 理论库存 | `dwd_algo_theory_stock_df.sql` | 从最近盘点、盘差、到货和高低峰消耗滚动计算理论库存。 |
| 11 | 每日进销事实 | `ads_jxc_scm_shop_material_purchase_sales_df.sql` | 核查表近期到货、销售/消耗和预计到货展示的直接来源。 |
| 12 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 把库存、在途、盘点、理论库存和进销事实带入策略输入。 |
| 13 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认库存相关字段是否进入 Python 策略输入。 |
| 14 | 期初库存计算 | `beginningInventory.py` | 把实时库存、在途、今日到货、理论库存和交期转成销售日前可抵扣库存。 |
| 15 | 扣减计算 | `deduct.py` | 目标库存扣减期初库存后形成基础推荐差额。 |
| 16 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认库存、在途、盘点和理论库存最终展示及状态解释。 |
| 17 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后库存相关字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生/配置指标
- 计算/取值规则：水位线本身优先来自海豹 `shuiweixian` 配置的 `inventoryLevel`；如果配置值为 `FZScountlevel` 或 `ZScountlevel`，策略会动态改算为 `ceil(高峰/低峰系数 * 高峰均销 + 近30天最大出库)`，并同步改写水位线单位。
- 公式/分支：水位线法扣减规则为 `order_num_base = order_num * 单位分子 / 单位分母`，`deduct = order_num_base if beginning_inventory <= inventory_level else 0`；若计算日是不可开货日则强制 `deduct = 0`。这里的 `inventory_level` 是判断阈值，真正推荐量还要经过规格和兜底。
- 最源头出处：配置源头为 `src_scm_config_field_value_group_hf` 中 `config_code='shuiweixian'`，经 `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 按门店、分类、物料通配和优先级解析；动态水位线还依赖 `dwd_algo_material_inspec_hood_df` 的高峰均销/近30天最大出库。
- 策略输入上游：`dwd_strategy_inputdata_merge_hf.sql` 合并 `inventory_level/order_num/order_num_unit` 后给 `deduct.py`；单位换算来自 `dwd_strategy_inputdata_normal_remake_hf.sql` 的 `bom`。
- 核查表落表口径：核查表从策略日志或策略输入字段解析水位线相关值后落表，ADS 层透传。

## 排查边界
- 库存路径只保留会改变期初库存、理论库存、在途或展示口径的节点；库存监控、BI 汇总和飞书推送只在 case 现象指向它们时再进入。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
