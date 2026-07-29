# argo_2.ads_argo_material_cover_df

## 来源任务
- `knowledge/code/ads_argo_all_summary_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mid_cover_ratio` | `DOUBLE` | 中台智能开货物料覆盖率 |
| `all_money` | `DOUBLE` | 历史开货总金额 |
| `mid_cover_money` | `DOUBLE` | 智能开货物料金额 |
| `mid_cover_money_ratio` | `DOUBLE` | 智能开货物料金额占比 |
| `intel_but_not_money` | `DOUBLE` | 可智能开货但是非智能开货_总金额 |
| `intel_but_not_money_ratio` | `DOUBLE` | 可智能开货但是非智能开货_总金额占全部总金额的比例 |
| `intel_but_not_num_ratio` | `DOUBLE` | 可智能开货但暂未智能开货数量占比 |
| `beef_money` | `DOUBLE` | 鲜牛肉金额 |
| `not_intel_open_stat` | `STRING` | 曾经可智能现在已蜀海不可开货占比 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
