# t_set_refer_order

## 指标关键字
- `t_set_refer_order`
- `物料集T日参考订货`

## 指标含义
- 字段类型：`DOUBLE`
- 业务口径：物料集T日参考订货

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`预测销量与高低峰 / 策略输入宽表 / 订货策略`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`预测销量与高低峰 / 消耗品策略 / 策略输入宽表 / 订货策略`
- 排查意图：按菜品/BOM 转物料预测、物料预测融合、高低峰和昨日销量修正、策略输入、目标库存和核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | BOM 区域与物料映射 | `dwd_bom_relate_view_df.sql` | 菜品预测要转成物料预测时，先确认门店菜品 BOM 选择。 |
| 2 | 菜品销量预测 | `ads_forecast_dish_sale_data_df.sql` | 确认菜品预测、人工权重、小料台补造和门店编码映射。 |
| 3 | 菜品预测转物料预测 | `dwd_forecast_dish_sale_data_dish_df.sql` | 按 BOM 用量、损耗率和单位换算把菜品预测汇总到门店物料。 |
| 4 | 物料预测融合与标准差修正 | `ads_forecast_data_fusion_std_fix_df.sql` | 融合物料预测、历史均值、标准差、分类和门店组织，形成未来预测输入。 |
| 5 | 库存销售扣减重构 | `dws_chain_scm_material_change_record_df.sql` | 高低峰和参考订货的销量基础，确认切日、BOM 扣减和替换物料。 |
| 6 | 高低峰均销修正 | `ads_algo_material_avg_dailysales_fix_df.sql` | 按样本、黑名单、营销日历和异常销量过滤形成高低峰参考。 |
| 7 | 昨日销量与未来历史参考 | `dwd_jxc_store_material_yesterday_sales_df.sql` | 确认昨日销量、未来日期参考销量和酒水直接使用分支。 |
| 8 | 物料历史销售与新品信息 | `dwd_jxc_store_material_sale_data_df.sql` | 确认 7/14 日均销、新品标识和新品昨日销量。 |
| 9 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 把预测列表、高低峰、昨日销量和新品输入带入策略输入。 |
| 10 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认需求侧字段进入 Python 策略输入。 |
| 11 | 目标库存计算 | `targetInventory.py` | 按预测、参考订货、高低峰、安全天数和上下限形成目标库存。 |
| 12 | 兜底修正 | `hood.py` | 对异常值、库存周转、短保、冷冻或特殊场景做上下限修正。 |
| 13 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 确认预测、高低峰、参考订货和新品字段最终展示。 |
| 14 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后需求字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生参考订货指标
- 计算/取值规则：物料集 T+0 参考订货通常按日期属性在高峰/低峰参考之间选择；若对象命中消耗品结果，则未来参考订货任务会从消耗品目标库存表取高低峰参考值补写。
- 最源头出处：普通路径来自 `dws_chain_scm_material_wlj_dwl_df` 的高/低峰到货量和 `ads_alg_ieos_marketing_calendar_df.sql` 日期属性；消耗品路径来自 `dwd_small_start_inventory_df.sql`，其上游盘点点位由 `dwd_chain_scm_material_record_df.sql` 筛选。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 从 `ads_algo_future_refer_order_df` 按门店物料透传。
- 策略输入上游：`targetInventory.py` 的输入来自 `dwd_strategy_inputdata_merge_hf.sql`；继续向上追溯 `dwd_strategy_inputdata_normal_remake_hf.sql` 的基础事实，并结合 `dwd_strategy_inputdata_yy_feishu_remake_hf.sql` / `dwd_strategy_inputdata_yy_sealstock_remake_hf.sql` 的配置约束。

## 排查边界
- 预测监控、BI 同步和飞书任务不作为默认计算路径；除非 case 现象是监控或展示不一致。
- 用户提到“消耗品、真实消耗、盘点区间、盘点间隔、短区间、缺货”时，先检查 `ads_algo_future_refer_order_df.sql` 是否从消耗品结果补写，再查 `dwd_chain_scm_material_record_df.sql` 和 `dwd_small_start_inventory_df.sql` 的对象盘点区间。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
