# dish_dd

## 指标关键字
- `dish_dd`
- `新品已售天数`

## 指标含义
- 字段类型：`STRING`
- 业务口径：新品已售天数

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`新品菜品与 BOM 映射 / 推荐核查表 / 后端推送`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`新品菜品与 BOM 映射 / 推荐核查表 / 后端推送`
- 排查意图：按新品菜品记录、门店编码映射、菜品 BOM 转物料、新品类型汇总、核查展示的顺序排查。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 门店组织映射 | `ads_algo_gyl_base_organization_day_df` | 用门店编码或老门店编码映射到 POS 门店。 |
| 2 | 新品已售天数来源 | `src_feishu_dwd_dish_new_df` | 提供菜品维度新品已售天数。 |
| 3 | 门店菜品 BOM | `dwd_bom_relate_view_df.sql` | 确认门店菜品使用的 BOM。 |
| 4 | BOM 用料明细 | `src_aidish_pro_bom_stock_consume_df` | 把菜品新品天数映射到物料。 |
| 5 | 新品类型物料汇总 | `dwd_dishnew_bom_material_df.sql` | 生成新品类型供新品天数表关联。 |
| 6 | 新品天数/类型汇总 | `dwd_algo_dish_new_days_type_df.sql` | 生成新品已售天数、新品上线天数和新品类型。 |
| 7 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 核查表关联新品天数/类型结果用于展示。 |
| 8 | 核查 ADS 输出 | `ads_algo_material_recommend_check_df.sql` | 确认 ADS 层过滤后新品字段是否仍可查询。 |

## 计算规则/公式
- 字段性质：衍生新品字段
- 计算/取值规则：从飞书新品菜品表取菜品已售天数，经门店菜品 BOM 映射到物料；同一门店物料关联多个新品菜品时，取 `dish_dd` 最小的一条。
- 公式/分支：`ROW_NUMBER() OVER (PARTITION BY pos_store_id, material_code ORDER BY dish_dd ASC) = 1`；核查表再输出 `ROUND(dish_dd,0)`。
- 最源头出处：`src_feishu_dwd_dish_new_df.dish_dd`；门店映射来自 `ads_algo_gyl_base_organization_day_df`；菜品到物料映射来自 `dwd_bom_relate_view_df` 和 `src_aidish_pro_bom_stock_consume_df`，BOM 用料同门店菜品物料按 `stock_usage` 降序取第一条。
- 核查表落表口径：`dwd_algo_dish_new_days_type_df.sql` 产出后，`dwd_algo_material_recommend_check_df.sql` 按门店物料关联并四舍五入到 0 位，后续核查 ADS 透传。
- 策略输入上游：该字段未进入 `dwd_strategy_inputdata_merge_hf.sql` 或订货策略 Python；排查时以新品菜品源表、BOM 映射和核查表关联为主。

## 排查边界
- 预测监控、BI 同步和飞书任务不作为默认计算路径；除非 case 现象是监控或展示不一致。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
