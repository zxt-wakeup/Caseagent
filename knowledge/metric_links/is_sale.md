# is_sale

## 指标关键字
- `is_sale`
- `菜品是否下架`

## 指标含义
- 字段类型：`STRING`
- 业务口径：菜品是否下架

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`BOM菜品与物料映射 / 策略输入宽表 / 推荐核查表`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`BOM菜品与物料映射 / 策略输入宽表 / 推荐核查表`
- 排查意图：按 BOM 区域选择、BOM 明细、菜品状态聚合、新品映射、策略输入和核查状态解释的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 策略输入 -> 策略计算 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | BOM 白名单门店 | `src_feishu_bom_store_df.py` | 确认门店是否走升级 BOM 选择逻辑。 |
| 2 | BOM 区域选择 | `dwd_bom_relate_view_df.sql` | 按门店/城市/全国优先级选择有效 BOM，并处理替换库存影响。 |
| 3 | BOM 基础明细 | `dwd_jxc_bom_base_data_df.sql` | 展开菜品到物料用量、库存单位和损耗率。 |
| 4 | 菜品状态输入 | `dwd_dish_status_df.sql` | 关联堂食、宴请、外卖和小料台菜品状态。 |
| 5 | 菜品状态聚合 | `dwd_dish_data_aggregate_df.sql` | 按门店物料保留用于判断的菜品状态，确认是否有有效在售菜品。 |
| 6 | 新品菜品物料映射 | `dwd_dishnew_bom_material_df.sql` | 新品无预测或新品物料映射场景检查新品、BOM 和优先级物料。 |
| 7 | 菜品预测转物料预测 | `dwd_forecast_dish_sale_data_dish_df.sql` | 预测需要经 BOM 转物料时，确认该转换是否成功。 |
| 8 | 策略输入基础事实层 | `dwd_strategy_inputdata_normal_remake_hf.sql` | 把 BOM、菜品状态和新品信息带入策略输入。 |
| 9 | 最终策略输入宽表 | `dwd_strategy_inputdata_merge_hf.sql` | 确认菜品/BOM 状态进入 Python 策略输入。 |
| 10 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 生成菜品未售卖、缺 BOM、新品无预测等状态解释。 |
| 11 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后目标物料是否仍展示。 |

## 计算规则/公式
- 字段性质：衍生状态字段
- 计算/取值规则：核查表先统计门店物料关联菜品中非在售或已删除的记录数；统计值大于 0 时输出“否”，否则输出“是”。
- 公式/分支：`dish_status.is_sale = SUM(IF(is_sale = 'Y' AND is_delete = 'N',0,1))`；最终 `IF(aa.is_sale > 0,'否','是') AS is_sale`。
- 最源头出处：`dwd_dish_status_df`，上游菜品状态来自 `cmdm.dim_itm_dish` 和 `ads_yc_store_dish_df`，菜品到物料关系来自 BOM 链路。
- 核查表落表口径：`dwd_algo_material_recommend_check_df.sql` 的 `dish_status` CTE 按 `pos_store_id + store_code + material_code` 聚合后输出。
- 策略输入上游：策略输入宽表也会消费菜品状态信息，但核查 ADS 的 `is_sale` 字段在核查 SQL 内直接用 `dwd_dish_status_df` 聚合判定；排查展示异常时先看核查表 CTE。

## 排查边界
- 菜品上下架监控不作为默认首轮路径；只有 case 现象是上下架告警或物料处理状态时再进入对应监控任务。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
