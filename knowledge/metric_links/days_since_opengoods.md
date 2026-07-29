# days_since_opengoods

## 指标关键字
- `days_since_opengoods`
- `物料加入智能开货天数`

## 指标含义
- 字段类型：`STRING`
- 业务口径：物料加入智能开货天数

## 指标归属（避免同名混淆）
- 结果表归属：当前 `ads_algo_material_recommend_check_df` ADS 任务显式输出的核查结果字段。
- 订货主模块口径：如果 case 明确目标表是 `ads_algo_material_recommend_check_df` 或“核查表/订货主表”，本字段先归入 `推荐核查表 / 订货主链路`，再按计算来源模块向上追溯。
- 计算来源模块：`门店物料主数据 / 推荐核查表 / 后端推送`。该模块表示字段值的上游来源、生成位置或改写位置，不代表同名字段在其他目标表也归属核查表链路。
- 同名指标边界：如果 case 指向库存、预测、BOM、特殊策略、监控告警、飞书推送、后端回抽等其他目标表，应以目标表自身产出代码和对应模块文档为主；本文件只作为核查表字段或核查表上游追溯入口。

## 归因范围
- 计算来源模块：`门店物料主数据 / 推荐核查表 / 后端推送`
- 排查意图：物料加入方式、最近盘点距开货日、加入智能开货天数、最近开货天数按源配置和历史订单先算补充表，再进核查表和后端展示。

## 先后顺序说明
- 下表按“上游事实/配置 -> 中间加工 -> 核查展示/推送”的方向排列。
- 同一阶段存在并行来源时，表中先列更靠近业务事实或配置的节点；实际排查时按 case 现象选择相关分支，不需要无差别扫描全部节点。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 门店申请记录 | `scm_sales_order_config_shop_material_approve_df`（当前代码快照未包含任务文件） | 确认门店申请加入或取消加入记录。 |
| 2 | 智能开货店物料配置 | `src_jxc_scm_open_goods_shop_material_df`（当前代码快照未包含任务文件） | 无申请记录时确认是否为运营配置。 |
| 3 | 智能开货店分类配置 | `src_jxc_scm_open_goods_shop_category_df`（当前代码快照未包含任务文件） | 确认是否由店分类配置自动展开。 |
| 4 | 物料分类关系 | `src_jxc_scm_material_category_rel_df`（当前代码快照未包含任务文件） | 自动加入逻辑需要物料分类匹配。 |
| 5 | 门店物料主数据 | `dwd_jxc_store_material_base_df.sql` | 确认目标门店物料已进入智能开货主数据。 |
| 6 | 盘点明细源 | `src_chain_scm_inventory_count_details_df`（当前代码快照未包含任务文件） | 计算最近盘点距开货日天数。 |
| 7 | 在途订单快照 | `dwd_stock_goods_ontheway_snapshot_hf.sql` | 历史开货交货日期和数量通常依赖订单/明细口径。 |
| 8 | 智能开货方式和天数补充 | `ads_algo_open_store_type_df.sql` | 集中计算加入方式、盘点天数、加入天数和最近开货天数。 |
| 9 | 推荐核查表 DWD | `dwd_algo_material_recommend_check_df.sql` | 核查表关联补充结果用于展示。 |
| 10 | 后端产品化推送 | `de_ads_algo_material_recommend_check_df_product`（当前代码快照未包含任务文件） | 核查表正常但后端不展示时检查字段同步。 |

## 计算规则/公式
- 字段性质：衍生天数字段
- 计算/取值规则：把显式店物料配置和店分类自动展开两类来源合并，分别用配置创建时间计算加入天数，再按门店物料取天数最大的一条。
- 公式/分支：`days_since_opengoods = DATEDIFF(TO_DATE(today), TO_DATE(create_time))`；窗口为 `ROW_NUMBER() OVER (PARTITION BY material_code, pos_store_id ORDER BY days_since_opengoods DESC)`，保留 `rn = 1`。
- 最源头出处：显式配置来自 `src_jxc_scm_open_goods_shop_material_df.create_time` 且 `deleted = 0`；自动展开来自 `src_jxc_scm_open_goods_shop_category_df.create_time` 且 `deleted = 0 AND type = 0`，再通过 `src_jxc_scm_material_category_rel_df` 匹配物料，并排除已存在未删除店物料配置的记录。
- 核查表落表口径：`ads_algo_open_store_type_df.sql` 产出后，`dwd_algo_material_recommend_check_df.sql` 按门店物料关联；最终 SELECT 对该字段空值置 0。
- 策略输入上游：该字段未进入 `dwd_strategy_inputdata_merge_hf.sql` 或订货策略 Python；排查时以智能开货配置和开货方式补充表为主。

## 排查边界
- 该路径只解释加入方式和历史天数字段；推荐量异常仍应回到策略、库存或预测路径。
- 字段链路只保留首轮归因需要的关键计算、过滤、改写和同步节点；同名字段在无关报表、监控汇总或历史备份中的重复出现不纳入首轮路径。
- 如果这些关键节点无法解释 case，再按模块文档的直接上游继续扩展，而不是从字段全量出现列表扩散。
