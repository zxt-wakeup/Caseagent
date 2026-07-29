# 近14天到货展示

## 指标关键字
- 近14天到货展示
- 过去14天到货
- `last14_arrived`
- KPAD 到货展示

## 指标含义
- 字段类型：KPAD 展示指标。
- 业务口径：从门店物料每日进销事实中取近 14 天有效到货记录，拼成 KPAD 展示窗口。

## 指标归属（避免同名混淆）
- 主要归因模块：KPAD近14天开货展示。
- 结果表边界：推荐核查表的 `last14_arrived` 只可作为字段来源之一，不能替代 KPAD 推送成功判断。

## 归因范围
- 优先看 KPAD 目标结果表是否有记录，再看近 14 天窗口、8 点业务日切分、补零和到货事实。

## 计算路径（关键节点）
| 顺序 | 关键节点 | 任务文件 | 归因作用 |
| --- | --- | --- | --- |
| 1 | 物料流水源 | `src_chain_scm_material_change_record_hi`（当前代码快照未包含任务文件） | 提供开货、收货或库存变更事实。 |
| 2 | 单位换算 | `dwd_jxc_scm_stock_material_unit_df.sql` | 产出 `alg_prd.dwd_jxc_scm_stock_material_unit_df`，统一展示单位。 |
| 3 | 每日进销事实 | `ads_jxc_scm_shop_material_purchase_sales_df.sql` | 产出 KPAD 近 14 天展示的核心记录。 |
| 4 | 推荐核查补充 | `ads_algo_material_recommend_check_df.sql` | 可补充预计交货日期等字段。 |
| 5 | KPAD 展示判断 | `ads_jxc_scm_shop_material_purchase_sales_df.sql` | 目标分区有门店物料记录即表示推送成功。 |

## 计算规则/公式
- 计算/取值规则：按业务日期窗口取近 14 天到货或进销记录，必要时做缺失补零和单位换算。
- 最源头出处：物料变更流水和每日进销事实。
- 核查表落表口径：推荐核查表不能作为 KPAD 推送成功依据。

## 排查边界
- KPAD 是否成功推送只看 KPAD 结果表；不要用推荐核查表下发状态替代。
